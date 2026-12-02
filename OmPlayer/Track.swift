import Foundation

enum Section: CaseIterable {
    case chants, sounds, mine

    var title: String {
        switch self {
        case .chants: "Chants & Mantras"
        case .sounds: "Bowls, Gongs & Bells"
        case .mine: "My Audio"
        }
    }
}

struct Track: Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let url: URL
    let imageName: String
    let section: Section

    static let defaultImage = "img_lotus"
}
