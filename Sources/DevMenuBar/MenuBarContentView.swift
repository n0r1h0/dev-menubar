import SwiftUI
import AppKit

struct MenuBarContentView: View {
    @ObservedObject var brewMonitor: BrewMonitor
    @ObservedObject var npmMonitor: NpmMonitor
    @ObservedObject private var l10n = Localizer.shared
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        Text("\(AppVersion.appName) — \(l10n.string(.versionFormat, AppVersion.displayVersion))")
            .foregroundStyle(.secondary)

        Divider()

        Text("Homebrew").foregroundStyle(.secondary)
        brewSection

        Divider()

        Text("npm").foregroundStyle(.secondary)
        npmSection

        Divider()

        Button(l10n.string(.checkNow)) {
            Task { await brewMonitor.checkAll() }
            Task { await npmMonitor.checkAll() }
        }

        Button(l10n.string(.preferences)) {
            NSApp.activate(ignoringOtherApps: true)
            openSettings()
        }

        Divider()

        Button(l10n.string(.quit)) {
            NSApplication.shared.terminate(nil)
        }
    }

    @ViewBuilder
    private var brewSection: some View {
        if brewMonitor.corePending {
            Button(l10n.string(.brewCoreUpdateAvailableFormat, brewMonitor.coreVersion)) {
                brewMonitor.runCoreUpdate()
            }
        } else {
            Text(l10n.string(.brewCoreUpToDateFormat, brewMonitor.coreVersion))
        }

        let pendingCount = brewMonitor.upgradablePendingCount
        if pendingCount > 0 {
            Button(l10n.string(.upgradeAllPendingFormat, pendingCount)) {
                brewMonitor.upgradeAllPending()
            }
        }

        Menu(l10n.string(.brewFormulaSectionFormat, brewMonitor.formulaOutdated.count)) {
            if brewMonitor.formulaOutdated.isEmpty {
                Text(l10n.string(.upToDate))
            } else {
                if !brewMonitor.upgradableNames(for: .formula).isEmpty {
                    Button(l10n.string(.upgradeAll)) { brewMonitor.upgrade(category: .formula, package: nil) }
                    Divider()
                }
                ForEach(brewMonitor.formulaOutdated, id: \.self) { pkg in
                    brewPackageMenu(pkg: pkg, category: .formula)
                }
            }
        }

        Menu(l10n.string(.brewCaskSectionFormat, brewMonitor.caskOutdated.count)) {
            if brewMonitor.caskOutdated.isEmpty {
                Text(l10n.string(.upToDate))
            } else {
                if !brewMonitor.upgradableNames(for: .cask).isEmpty {
                    Button(l10n.string(.upgradeAll)) { brewMonitor.upgrade(category: .cask, package: nil) }
                    Divider()
                }
                ForEach(brewMonitor.caskOutdated, id: \.self) { pkg in
                    brewPackageMenu(pkg: pkg, category: .cask)
                }
            }
        }
    }

    @ViewBuilder
    private func brewPackageMenu(pkg: String, category: BrewCategory) -> some View {
        let excluded = brewMonitor.isExcluded(pkg, category: category)
        Menu(excluded ? "📌 \(pkg)" : pkg) {
            Button(l10n.string(.upgradeThisPackage)) { brewMonitor.upgrade(category: category, package: pkg) }
            Toggle(l10n.string(.excludeFromUpgradeAll), isOn: Binding(
                get: { brewMonitor.isExcluded(pkg, category: category) },
                set: { brewMonitor.setExcluded(pkg, category: category, excluded: $0) }
            ))
        }
    }

    @ViewBuilder
    private var npmSection: some View {
        if npmMonitor.npmNotFound {
            Text(l10n.string(.npmNotFoundWarning))
                .foregroundStyle(.secondary)
        }

        if let core = npmMonitor.npmCoreOutdated {
            Menu(l10n.string(.npmCoreUpdateAvailableFormat, core.current, core.latest)) {
                Button(l10n.string(.upgradeThisPackage)) { npmMonitor.upgradeCore() }
                Button(l10n.string(.npmHoldAtThisVersion)) { npmMonitor.setExcluded("npm", true) }
            }
        } else if let held = npmMonitor.excludedCoreOutdated {
            Menu(l10n.string(.npmCoreOnHoldFormat, held.current, held.latest)) {
                Button(l10n.string(.upgradeThisPackage)) { npmMonitor.upgradeCore() }
                Button(l10n.string(.removeFromExclusion)) { npmMonitor.setExcluded("npm", false) }
            }
        } else {
            Text(l10n.string(.npmCoreUpToDateFormat, npmCurrentVersion))
        }

        if npmMonitor.npmCoreOutdated != nil || !npmMonitor.upgradablePackages.isEmpty {
            Button(l10n.string(.upgradeAllPendingFormat, npmTotalPendingCount)) {
                npmMonitor.upgradeAllPending()
            }
        }

        Menu(l10n.string(.npmPackagesSectionFormat, npmMonitor.packagesOutdated.count)) {
            if npmMonitor.packagesOutdated.isEmpty {
                Text(l10n.string(.upToDate))
            } else {
                if !npmMonitor.upgradablePackages.isEmpty {
                    Button(l10n.string(.upgradeAll)) { npmMonitor.upgradeAllPackages() }
                    Divider()
                }
                ForEach(npmMonitor.packagesOutdated) { pkg in
                    npmPackageMenu(pkg: pkg)
                }
            }
        }

        if npmMonitor.bundledNpmOutdated != nil || !npmMonitor.bundledPackagesOutdated.isEmpty {
            Menu(l10n.string(.npmBundledSectionFormat, npmBundledPendingCount)) {
                if let bundled = npmMonitor.bundledNpmOutdated {
                    Menu(l10n.string(.npmBundledNpmUpdateFormat, bundled.current, bundled.latest)) {
                        Button(l10n.string(.upgradeThisPackage)) { npmMonitor.upgradeBundledNpm() }
                    }
                    if !npmMonitor.bundledPackagesOutdated.isEmpty {
                        Divider()
                    }
                }
                if !npmMonitor.bundledPackagesOutdated.isEmpty {
                    Button(l10n.string(.upgradeAll)) { npmMonitor.upgradeAllBundledPackages() }
                    Divider()
                    ForEach(npmMonitor.bundledPackagesOutdated) { pkg in
                        Button(l10n.string(.npmPackageVersionFormat, pkg.name, pkg.current, pkg.latest)) {
                            npmMonitor.upgradeBundledPackage(package: pkg.name, toVersion: pkg.latest)
                        }
                    }
                }
            }
        }

        if let error = npmMonitor.lastUpgradeError {
            Text(l10n.string(.npmLastErrorFormat, error))
        }
    }

    /// Mirrors `brewPackageMenu`: a 📌 marker on the name plus a shared
    /// "exclude from Upgrade All" toggle, instead of a separate on-hold list.
    @ViewBuilder
    private func npmPackageMenu(pkg: OutdatedPackage) -> some View {
        let excluded = npmMonitor.isExcluded(pkg.name)
        let label = l10n.string(.npmPackageVersionFormat, pkg.name, pkg.current, pkg.latest)
        Menu(excluded ? "📌 \(label)" : label) {
            Button(l10n.string(.upgradeThisPackage)) { npmMonitor.upgrade(package: pkg.name, toVersion: pkg.latest) }
            Toggle(l10n.string(.excludeFromUpgradeAll), isOn: Binding(
                get: { npmMonitor.isExcluded(pkg.name) },
                set: { npmMonitor.setExcluded(pkg.name, $0) }
            ))
        }
    }

    private var npmCurrentVersion: String {
        npmMonitor.npmCoreOutdated?.current ?? npmMonitor.excludedCoreOutdated?.current ?? ""
    }

    private var npmTotalPendingCount: Int {
        npmMonitor.upgradablePackages.count + (npmMonitor.npmCoreOutdated != nil ? 1 : 0)
    }

    private var npmBundledPendingCount: Int {
        npmMonitor.bundledPackagesOutdated.count + (npmMonitor.bundledNpmOutdated != nil ? 1 : 0)
    }
}
