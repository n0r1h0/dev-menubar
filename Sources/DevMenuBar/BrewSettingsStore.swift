import Foundation

final class BrewSettingsStore {
    static let shared = BrewSettingsStore()
    private let defaults = UserDefaults.standard

    func intervalMinutes(for category: BrewCategory) -> Double {
        let key = key(category, "intervalMinutes")
        if defaults.object(forKey: key) == nil {
            return defaultIntervalMinutes(category)
        }
        return defaults.double(forKey: key)
    }

    func interval(for category: BrewCategory) -> TimeInterval {
        intervalMinutes(for: category) * 60
    }

    func setInterval(_ minutes: Double, for category: BrewCategory) {
        defaults.set(minutes, forKey: key(category, "intervalMinutes"))
        defaults.synchronize()
    }

    func autoUpgrade(for category: BrewCategory) -> Bool {
        defaults.bool(forKey: key(category, "auto"))
    }

    func setAutoUpgrade(_ value: Bool, for category: BrewCategory) {
        defaults.set(value, forKey: key(category, "auto"))
        defaults.synchronize()
    }

    func excludedPackages(for category: BrewCategory) -> Set<String> {
        Set(defaults.stringArray(forKey: key(category, "excludedPackages")) ?? [])
    }

    func setExcludedPackages(_ packages: Set<String>, for category: BrewCategory) {
        defaults.set(Array(packages), forKey: key(category, "excludedPackages"))
        defaults.synchronize()
    }

    private func defaultIntervalMinutes(_ category: BrewCategory) -> Double {
        switch category {
        case .core: return 60
        case .formula: return 180
        case .cask: return 360
        }
    }

    private func key(_ category: BrewCategory, _ suffix: String) -> String {
        "brewMenuBar.\(category.rawValue).\(suffix)"
    }
}
