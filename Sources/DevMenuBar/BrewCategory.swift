import Foundation

enum BrewCategory: String, CaseIterable, Identifiable {
    case core, formula, cask

    var id: String { rawValue }

    var l10nKey: L10nKey {
        switch self {
        case .core: return .brewTabCore
        case .formula: return .brewTabFormula
        case .cask: return .brewTabCask
        }
    }
}
