import Foundation
import Combine

enum AppLanguage: String, CaseIterable, Identifiable {
    case system, ja, en

    var id: String { rawValue }

    /// Concrete (non-"system") languages, for building an explicit picker choice list.
    static var concreteCases: [AppLanguage] { [.ja, .en] }

    var displayName: String {
        switch self {
        case .system: return ""
        case .ja: return "日本語"
        case .en: return "English"
        }
    }
}

enum L10nKey: String {
    // Shared across Homebrew / npm sections
    case tabGeneral
    case launchAtLogin
    case language
    case languageSystemOption
    case checkFrequency
    case interval15m
    case interval30m
    case interval1h
    case interval3h
    case interval6h
    case interval12h
    case interval24h
    case autoUpgrade
    case autoUpgradeOnDescription
    case autoUpgradeOffDescription
    case versionFormat
    case checkNow
    case preferences
    case quit
    case upgradeAll
    case upgradeAllPendingFormat
    case upToDate
    case notifyCountBodyFormat
    case notifyUpdateAvailableBody
    case upgradeThisPackage
    case removeFromExclusion
    case noExcludedPackages
    /// Shared exclude-from-bulk-upgrade wording — same Toggle label for a
    /// pinned Homebrew formula/cask and a held npm global package, so the
    /// two package lists read the same way.
    case excludeFromUpgradeAll
    case excludedPackagesSectionFormat

    // Homebrew-specific
    case brewCoreUpdateAvailableFormat
    case brewCoreUpToDateFormat
    case brewFormulaSectionFormat
    case brewCaskSectionFormat
    case brewTabCore
    case brewTabFormula
    case brewTabCask
    case brewNotifyCoreTitle

    // npm-specific
    case npmCoreUpdateAvailableFormat
    case npmCoreUpToDateFormat
    case npmCoreOnHoldFormat
    case npmPackagesSectionFormat
    case npmHoldAtThisVersion
    case npmTabCore
    case npmTabPackages
    case npmNotifyCoreTitle
    case npmNotFoundWarning
    case npmPackageVersionFormat
    case npmUpgradeFailedTitle
    case npmBundledNpmUpdateFormat
    case npmBundledSectionFormat
    case npmLastErrorFormat
}

@MainActor
final class Localizer: ObservableObject {
    static let shared = Localizer()

    /// The user's language preference: an explicit choice, or `.system` to
    /// always track the Mac's current language setting.
    @Published var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: "devMenuBar.language")
            UserDefaults.standard.synchronize()
        }
    }

    /// The language actually used for lookups: `language` itself, or the
    /// resolved system language when `language == .system`.
    private var resolvedLanguage: AppLanguage {
        guard language == .system else { return language }
        let preferred = Locale.preferredLanguages.first ?? "en"
        return preferred.hasPrefix("ja") ? .ja : .en
    }

    private init() {
        if let saved = UserDefaults.standard.string(forKey: "devMenuBar.language"),
           let lang = AppLanguage(rawValue: saved) {
            language = lang
        } else {
            language = .system
        }
    }

    func string(_ key: L10nKey) -> String {
        table[key]?[resolvedLanguage] ?? key.rawValue
    }

    func string(_ key: L10nKey, _ count: Int) -> String {
        let format = table[key]?[resolvedLanguage] ?? key.rawValue
        return String(format: format, count)
    }

    func string(_ key: L10nKey, _ value: String) -> String {
        let format = table[key]?[resolvedLanguage] ?? key.rawValue
        return String(format: format, value)
    }

    func string(_ key: L10nKey, _ value1: String, _ value2: String) -> String {
        let format = table[key]?[resolvedLanguage] ?? key.rawValue
        return String(format: format, value1, value2)
    }

    func string(_ key: L10nKey, _ value1: String, _ value2: String, _ value3: String) -> String {
        let format = table[key]?[resolvedLanguage] ?? key.rawValue
        return String(format: format, value1, value2, value3)
    }

    private let table: [L10nKey: [AppLanguage: String]] = [
        .tabGeneral: [.ja: "全般", .en: "General"],
        .launchAtLogin: [.ja: "ログイン時に自動起動", .en: "Launch at Login"],
        .language: [.ja: "言語", .en: "Language"],
        .languageSystemOption: [.ja: "システムに従う", .en: "Follow System"],
        .checkFrequency: [.ja: "チェック頻度", .en: "Check Frequency"],
        .interval15m: [.ja: "15分", .en: "15 minutes"],
        .interval30m: [.ja: "30分", .en: "30 minutes"],
        .interval1h: [.ja: "1時間", .en: "1 hour"],
        .interval3h: [.ja: "3時間", .en: "3 hours"],
        .interval6h: [.ja: "6時間", .en: "6 hours"],
        .interval12h: [.ja: "12時間", .en: "12 hours"],
        .interval24h: [.ja: "24時間", .en: "24 hours"],
        .autoUpgrade: [.ja: "自動でアップグレードする", .en: "Automatically upgrade"],
        .autoUpgradeOnDescription: [
            .ja: "更新を検出したら自動的にアップグレードを実行します",
            .en: "When an update is detected, upgrade runs automatically."
        ],
        .autoUpgradeOffDescription: [
            .ja: "更新を検出したら通知のみ行い、メニューから手動で実行します",
            .en: "When an update is detected, you'll only get a notification — run it manually from the menu."
        ],
        .versionFormat: [.ja: "バージョン %@", .en: "Version %@"],
        .checkNow: [.ja: "今すぐチェック", .en: "Check Now"],
        .preferences: [.ja: "環境設定...", .en: "Preferences..."],
        .quit: [.ja: "終了", .en: "Quit"],
        .upgradeAll: [.ja: "すべて更新", .en: "Upgrade All"],
        .upgradeAllPendingFormat: [.ja: "すべて更新 (%d件)", .en: "Upgrade All (%d)"],
        .upToDate: [.ja: "最新です", .en: "Up to date"],
        .notifyCountBodyFormat: [.ja: "%d件の更新があります", .en: "%d update(s) available"],
        .notifyUpdateAvailableBody: [.ja: "更新があります", .en: "An update is available"],
        .upgradeThisPackage: [.ja: "このパッケージを更新", .en: "Upgrade This Package"],
        .removeFromExclusion: [.ja: "解除", .en: "Remove"],
        .noExcludedPackages: [.ja: "対象はありません", .en: "None"],
        .excludeFromUpgradeAll: [.ja: "「すべて更新」の対象外にする", .en: "Exclude from Upgrade All"],
        .excludedPackagesSectionFormat: [.ja: "除外中のパッケージ (%d件)", .en: "Excluded Packages (%d)"],

        .brewCoreUpdateAvailableFormat: [
            .ja: "Homebrew: %@ (更新あり) — brew update を実行",
            .en: "Homebrew: %@ (Update available) — Run brew update"
        ],
        .brewCoreUpToDateFormat: [
            .ja: "Homebrew: %@ (最新)",
            .en: "Homebrew: %@ (Latest)"
        ],
        .brewFormulaSectionFormat: [.ja: "Formula (%d件)", .en: "Formula (%d)"],
        .brewCaskSectionFormat: [.ja: "Cask (%d件)", .en: "Cask (%d)"],
        .brewTabCore: [.ja: "Homebrew本体", .en: "Homebrew Core"],
        .brewTabFormula: [.ja: "Formula", .en: "Formula"],
        .brewTabCask: [.ja: "Cask", .en: "Cask"],
        .brewNotifyCoreTitle: [.ja: "Homebrew本体", .en: "Homebrew Core"],

        .npmCoreUpdateAvailableFormat: [
            .ja: "npm: %@ → %@ (更新あり)",
            .en: "npm: %@ → %@ (Update available)"
        ],
        .npmCoreUpToDateFormat: [
            .ja: "npm: %@ (最新)",
            .en: "npm: %@ (Latest)"
        ],
        .npmCoreOnHoldFormat: [
            .ja: "npm: %@ → %@ (据え置き中)",
            .en: "npm: %@ → %@ (On Hold)"
        ],
        .npmPackagesSectionFormat: [.ja: "グローバルパッケージ (%d件)", .en: "Global Packages (%d)"],
        .npmHoldAtThisVersion: [.ja: "このバージョンで据え置く", .en: "Hold at This Version"],
        .npmTabCore: [.ja: "npm本体", .en: "npm Core"],
        .npmTabPackages: [.ja: "グローバルパッケージ", .en: "Global Packages"],
        .npmNotifyCoreTitle: [.ja: "npm本体", .en: "npm Core"],
        .npmNotFoundWarning: [
            .ja: "npmコマンドが見つかりません(ログインシェルのPATH設定を確認してください)",
            .en: "npm command not found (check your login shell's PATH configuration)"
        ],
        .npmPackageVersionFormat: [.ja: "%@ (%@ → %@)", .en: "%@ (%@ → %@)"],
        .npmUpgradeFailedTitle: [.ja: "更新に失敗しました", .en: "Upgrade Failed"],
        .npmBundledNpmUpdateFormat: [
            .ja: "npm (Node同梱): %@ → %@ (更新あり)",
            .en: "npm (Node-bundled): %@ → %@ (Update available)"
        ],
        .npmBundledSectionFormat: [.ja: "Node同梱 (%d件)", .en: "Node-bundled (%d)"],
        .npmLastErrorFormat: [.ja: "⚠️ 更新失敗: %@", .en: "⚠️ Upgrade failed: %@"],
    ]
}
