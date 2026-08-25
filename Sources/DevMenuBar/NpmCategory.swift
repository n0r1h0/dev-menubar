import Foundation

enum NpmCategory: String, CaseIterable, Identifiable {
    case npmCore, packages

    var id: String { rawValue }

    var l10nKey: L10nKey {
        switch self {
        case .npmCore: return .npmTabCore
        case .packages: return .npmTabPackages
        }
    }
}
