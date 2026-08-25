import Foundation
import Combine
import UserNotifications

@MainActor
final class BrewMonitor: ObservableObject {
    @Published var corePending: Bool = false
    @Published var coreVersion: String = ""
    @Published var formulaOutdated: [String] = []
    @Published var caskOutdated: [String] = []
    @Published private(set) var isBusy: Bool = false
    @Published private var excludedFormula: Set<String> = []
    @Published private var excludedCask: Set<String> = []

    private var busyCount: Int = 0

    private var timers: [BrewCategory: Timer] = [:]
    private let settings = BrewSettingsStore.shared
    private let brewPath: String

    init() {
        self.brewPath = Self.locateBrew()
        self.excludedFormula = settings.excludedPackages(for: .formula)
        self.excludedCask = settings.excludedPackages(for: .cask)
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        for category in BrewCategory.allCases {
            reschedule(category)
        }
        Task { await checkAll() }
    }

    func isExcluded(_ package: String, category: BrewCategory) -> Bool {
        excludedSet(for: category).contains(package)
    }

    func setExcluded(_ package: String, category: BrewCategory, excluded: Bool) {
        var set = excludedSet(for: category)
        if excluded {
            set.insert(package)
        } else {
            set.remove(package)
        }
        switch category {
        case .formula: excludedFormula = set
        case .cask: excludedCask = set
        case .core: break
        }
        settings.setExcludedPackages(set, for: category)
    }

    /// All packages the user has pinned (excluded from "Upgrade All") for
    /// the category, regardless of whether they're currently outdated.
    func excludedNames(for category: BrewCategory) -> [String] {
        excludedSet(for: category).sorted()
    }

    /// Outdated packages for the category, minus the ones the user pinned
    /// via exclusion — this is what "Upgrade All" actually acts on.
    func upgradableNames(for category: BrewCategory) -> [String] {
        let names = category == .formula ? formulaOutdated : caskOutdated
        let excluded = excludedSet(for: category)
        return names.filter { !excluded.contains($0) }
    }

    var upgradablePendingCount: Int {
        upgradableNames(for: .formula).count + upgradableNames(for: .cask).count
    }

    private func excludedSet(for category: BrewCategory) -> Set<String> {
        switch category {
        case .formula: return excludedFormula
        case .cask: return excludedCask
        case .core: return []
        }
    }

    private static func locateBrew() -> String {
        for path in ["/opt/homebrew/bin/brew", "/usr/local/bin/brew"] {
            if FileManager.default.isExecutableFile(atPath: path) { return path }
        }
        return "/usr/local/bin/brew"
    }

    func reschedule(_ category: BrewCategory) {
        timers[category]?.invalidate()
        let interval = settings.interval(for: category)
        timers[category] = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { await self?.check(category) }
        }
    }

    func checkAll() async {
        for category in BrewCategory.allCases {
            await check(category)
        }
    }

    func check(_ category: BrewCategory) async {
        beginBusy()
        defer { endBusy() }
        switch category {
        case .core:
            await checkCore()
        case .formula:
            await checkPackages(category: .formula, flag: "--formula")
        case .cask:
            await checkPackages(category: .cask, flag: "--cask")
        }
    }

    func upgrade(category: BrewCategory, package: String?) {
        Task {
            beginBusy()
            defer { endBusy() }
            let flag = category == .formula ? "--formula" : "--cask"
            var args = ["upgrade", flag]
            if let package {
                args.append(package)
            } else {
                let names = upgradableNames(for: category)
                guard !names.isEmpty else { return }
                args.append(contentsOf: names)
            }
            _ = await runBrew(args)
            await check(category)
        }
    }

    func upgradeAllPending() {
        Task {
            beginBusy()
            defer { endBusy() }
            let formulaNames = upgradableNames(for: .formula)
            let caskNames = upgradableNames(for: .cask)
            if !formulaNames.isEmpty {
                _ = await runBrew(["upgrade", "--formula"] + formulaNames)
            }
            if !caskNames.isEmpty {
                _ = await runBrew(["upgrade", "--cask"] + caskNames)
            }
            await check(.formula)
            await check(.cask)
        }
    }

    func runCoreUpdate() {
        Task {
            beginBusy()
            defer { endBusy() }
            _ = await runBrew(["update"])
            await checkCore()
        }
    }

    private func beginBusy() {
        busyCount += 1
        isBusy = busyCount > 0
    }

    private func endBusy() {
        busyCount = max(0, busyCount - 1)
        isBusy = busyCount > 0
    }

    private func checkCore() async {
        let versionLine = await runBrew(["--version"]).output
            .split(separator: "\n")
            .first
            .map(String.init) ?? ""
        coreVersion = versionLine.replacingOccurrences(of: "Homebrew ", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let repo = await runBrew(["--repo"]).output.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !repo.isEmpty else { return }
        _ = await runGit(["-C", repo, "fetch", "--quiet", "origin"])
        let local = await runGit(["-C", repo, "rev-parse", "@"]).output.trimmingCharacters(in: .whitespacesAndNewlines)
        let remote = await runGit(["-C", repo, "rev-parse", "@{u}"]).output.trimmingCharacters(in: .whitespacesAndNewlines)
        let pending = !local.isEmpty && !remote.isEmpty && local != remote

        let wasPending = corePending
        corePending = pending

        if pending && !wasPending {
            notify(title: Localizer.shared.string(.brewNotifyCoreTitle), body: Localizer.shared.string(.notifyUpdateAvailableBody))
        }

        if pending && settings.autoUpgrade(for: .core) {
            _ = await runBrew(["update"])
            corePending = false
        }
    }

    private func checkPackages(category: BrewCategory, flag: String) async {
        _ = await runBrew(["update", "--quiet"])
        let output = await runBrew(["outdated", flag, "--quiet"]).output
        let names = output
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        let previousCount = category == .formula ? formulaOutdated.count : caskOutdated.count
        if category == .formula {
            formulaOutdated = names
        } else {
            caskOutdated = names
        }

        if !names.isEmpty && names.count != previousCount {
            notify(
                title: Localizer.shared.string(category.l10nKey),
                body: Localizer.shared.string(.notifyCountBodyFormat, names.count)
            )
        }

        if settings.autoUpgrade(for: category) {
            let toUpgrade = upgradableNames(for: category)
            if !toUpgrade.isEmpty {
                _ = await runBrew(["upgrade", flag] + toUpgrade)
                let remaining = await runBrew(["outdated", flag, "--quiet"]).output
                    .split(separator: "\n")
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
                if category == .formula { formulaOutdated = remaining } else { caskOutdated = remaining }
            }
        }
    }

    private func notify(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    private func runBrew(_ args: [String]) async -> (status: Int32, output: String) {
        await runProcess(executable: brewPath, args: args, extraPath: "/opt/homebrew/bin:/usr/local/bin")
    }

    private func runGit(_ args: [String]) async -> (status: Int32, output: String) {
        await runProcess(executable: "/usr/bin/git", args: args, extraPath: nil)
    }

    private func runProcess(executable: String, args: [String], extraPath: String?) async -> (status: Int32, output: String) {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: executable)
                process.arguments = args
                if let extraPath {
                    var env = ProcessInfo.processInfo.environment
                    env["PATH"] = extraPath + ":" + (env["PATH"] ?? "")
                    process.environment = env
                }
                let outPipe = Pipe()
                process.standardOutput = outPipe
                process.standardError = Pipe()
                do {
                    try process.run()
                } catch {
                    continuation.resume(returning: (-1, ""))
                    return
                }
                process.waitUntilExit()
                let data = outPipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? ""
                continuation.resume(returning: (process.terminationStatus, output))
            }
        }
    }
}
