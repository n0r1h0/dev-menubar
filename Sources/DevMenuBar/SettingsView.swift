import SwiftUI

struct SettingsView: View {
    @ObservedObject var brewMonitor: BrewMonitor
    @ObservedObject var npmMonitor: NpmMonitor
    @ObservedObject private var l10n = Localizer.shared

    var body: some View {
        TabView {
            GeneralSettingsView()
                .tabItem { Label(l10n.string(.tabGeneral), systemImage: "gearshape") }
            BrewSettingsView(monitor: brewMonitor)
                .tabItem { Label("Homebrew", systemImage: "shippingbox") }
            NpmSettingsView(monitor: npmMonitor)
                .tabItem { Label("npm", systemImage: "cube.box") }
        }
        .padding()
        .frame(width: 420, height: 340)
    }
}

struct GeneralSettingsView: View {
    @ObservedObject private var l10n = Localizer.shared
    @State private var launchAtLogin = LoginItemManager.isEnabled

    var body: some View {
        Form {
            Toggle(l10n.string(.launchAtLogin), isOn: $launchAtLogin)
                .onChange(of: launchAtLogin) { _, newValue in
                    LoginItemManager.setEnabled(newValue)
                }

            Picker(l10n.string(.language), selection: $l10n.language) {
                Text(l10n.string(.languageSystemOption)).tag(AppLanguage.system)
                ForEach(AppLanguage.concreteCases) { lang in
                    Text(lang.displayName).tag(lang)
                }
            }

            Section {
                HStack {
                    Text(AppVersion.appName)
                    Spacer()
                    Text(l10n.string(.versionFormat, AppVersion.displayVersion))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
    }
}

/// Homebrew's settings sub-tabs (Core / Formula / Cask) as a segmented
/// picker rather than a nested TabView, so the outer General/Homebrew/npm
/// tab bar stays the only tab strip on screen.
struct BrewSettingsView: View {
    @ObservedObject var monitor: BrewMonitor
    @ObservedObject private var l10n = Localizer.shared
    @State private var selected: BrewCategory = .core

    var body: some View {
        VStack {
            Picker("", selection: $selected) {
                ForEach(BrewCategory.allCases) { category in
                    Text(l10n.string(category.l10nKey)).tag(category)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.bottom, 8)

            BrewCategorySettingsView(category: selected, monitor: monitor)

            Spacer()
        }
        .padding()
    }
}

struct BrewCategorySettingsView: View {
    let category: BrewCategory
    @ObservedObject var monitor: BrewMonitor
    @ObservedObject private var l10n = Localizer.shared
    @State private var intervalMinutes: Double
    @State private var auto: Bool

    private var intervalOptions: [(L10nKey, Double)] {
        [
            (.interval15m, 15), (.interval30m, 30), (.interval1h, 60), (.interval3h, 180),
            (.interval6h, 360), (.interval12h, 720), (.interval24h, 1440)
        ]
    }

    init(category: BrewCategory, monitor: BrewMonitor) {
        self.category = category
        self.monitor = monitor
        _intervalMinutes = State(initialValue: BrewSettingsStore.shared.intervalMinutes(for: category))
        _auto = State(initialValue: BrewSettingsStore.shared.autoUpgrade(for: category))
    }

    var body: some View {
        Form {
            Picker(l10n.string(.checkFrequency), selection: $intervalMinutes) {
                ForEach(intervalOptions, id: \.1) { option in
                    Text(l10n.string(option.0)).tag(option.1)
                }
            }
            .onChange(of: intervalMinutes) { _, newValue in
                BrewSettingsStore.shared.setInterval(newValue, for: category)
                monitor.reschedule(category)
            }

            Toggle(l10n.string(.autoUpgrade), isOn: $auto)
                .onChange(of: auto) { _, newValue in
                    BrewSettingsStore.shared.setAutoUpgrade(newValue, for: category)
                }

            Text(l10n.string(auto ? .autoUpgradeOnDescription : .autoUpgradeOffDescription))
                .font(.caption)
                .foregroundStyle(.secondary)

            if category != .core {
                let excludedNames = monitor.excludedNames(for: category)
                Section(l10n.string(.excludedPackagesSectionFormat, excludedNames.count)) {
                    if excludedNames.isEmpty {
                        Text(l10n.string(.noExcludedPackages))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 4) {
                                ForEach(excludedNames, id: \.self) { pkg in
                                    HStack {
                                        Text(pkg)
                                        Spacer()
                                        Button(l10n.string(.removeFromExclusion)) {
                                            monitor.setExcluded(pkg, category: category, excluded: false)
                                        }
                                        .buttonStyle(.borderless)
                                    }
                                }
                            }
                        }
                        .frame(maxHeight: 100)
                    }
                }
            }
        }
        .id(category)
        .onChange(of: category) { _, newCategory in
            intervalMinutes = BrewSettingsStore.shared.intervalMinutes(for: newCategory)
            auto = BrewSettingsStore.shared.autoUpgrade(for: newCategory)
        }
    }
}

/// npm's settings sub-tabs (Core / Global Packages) as a segmented picker,
/// mirroring `BrewSettingsView`. The excluded-packages list is shown inline
/// on the Global Packages tab instead of a separate "On Hold" tab, matching
/// how `BrewCategorySettingsView` shows it inline on Formula/Cask.
struct NpmSettingsView: View {
    @ObservedObject var monitor: NpmMonitor
    @ObservedObject private var l10n = Localizer.shared
    @State private var selected: NpmCategory = .npmCore

    var body: some View {
        VStack {
            Picker("", selection: $selected) {
                ForEach(NpmCategory.allCases) { category in
                    Text(l10n.string(category.l10nKey)).tag(category)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.bottom, 8)

            NpmCategorySettingsView(category: selected, monitor: monitor)

            Spacer()
        }
        .padding()
    }
}

struct NpmCategorySettingsView: View {
    let category: NpmCategory
    @ObservedObject var monitor: NpmMonitor
    @ObservedObject private var l10n = Localizer.shared
    @State private var intervalMinutes: Double
    @State private var auto: Bool

    private var intervalOptions: [(L10nKey, Double)] {
        [
            (.interval15m, 15), (.interval30m, 30), (.interval1h, 60), (.interval3h, 180),
            (.interval6h, 360), (.interval12h, 720), (.interval24h, 1440)
        ]
    }

    init(category: NpmCategory, monitor: NpmMonitor) {
        self.category = category
        self.monitor = monitor
        _intervalMinutes = State(initialValue: NpmSettingsStore.shared.intervalMinutes(for: category))
        _auto = State(initialValue: NpmSettingsStore.shared.autoUpgrade(for: category))
    }

    var body: some View {
        Form {
            Picker(l10n.string(.checkFrequency), selection: $intervalMinutes) {
                ForEach(intervalOptions, id: \.1) { option in
                    Text(l10n.string(option.0)).tag(option.1)
                }
            }
            .onChange(of: intervalMinutes) { _, newValue in
                NpmSettingsStore.shared.setInterval(newValue, for: category)
                monitor.reschedule(category)
            }

            Toggle(l10n.string(.autoUpgrade), isOn: $auto)
                .onChange(of: auto) { _, newValue in
                    NpmSettingsStore.shared.setAutoUpgrade(newValue, for: category)
                }

            Text(l10n.string(auto ? .autoUpgradeOnDescription : .autoUpgradeOffDescription))
                .font(.caption)
                .foregroundStyle(.secondary)

            if category == .packages {
                // "npm" itself is held through the separate npm-core hold
                // menu, not this per-package list, so it's filtered out here.
                let excludedNames = monitor.excludedNames.filter { $0 != "npm" }
                Section(l10n.string(.excludedPackagesSectionFormat, excludedNames.count)) {
                    if excludedNames.isEmpty {
                        Text(l10n.string(.noExcludedPackages))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 4) {
                                ForEach(excludedNames, id: \.self) { pkg in
                                    HStack {
                                        Text(pkg)
                                        Spacer()
                                        Button(l10n.string(.removeFromExclusion)) {
                                            monitor.setExcluded(pkg, false)
                                        }
                                        .buttonStyle(.borderless)
                                    }
                                }
                            }
                        }
                        .frame(maxHeight: 100)
                    }
                }
            }
        }
        .id(category)
        .onChange(of: category) { _, newCategory in
            intervalMinutes = NpmSettingsStore.shared.intervalMinutes(for: newCategory)
            auto = NpmSettingsStore.shared.autoUpgrade(for: newCategory)
        }
    }
}
