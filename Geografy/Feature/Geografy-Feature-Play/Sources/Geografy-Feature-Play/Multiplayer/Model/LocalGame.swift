import Foundation
import Geografy_Core_Common
#if !os(tvOS)

/// What a multiplayer match plays. Every game the app has is here, so a room can play any of them.
public enum LocalGame: String, CaseIterable, Codable, Identifiable, Sendable, SelectableType {
    case quiz
    case mapPuzzle
    case pinDrop
    case speedRun
    case wordSearch

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .quiz: String(localized: "Quiz", bundle: .module)
        case .mapPuzzle: String(localized: "Map Puzzle", bundle: .module)
        case .pinDrop: String(localized: "Pin Drop", bundle: .module)
        case .speedRun: String(localized: "Speed Run", bundle: .module)
        case .wordSearch: String(localized: "Word Search", bundle: .module)
        }
    }

    public var icon: String {
        switch self {
        case .quiz: "gamecontroller.fill"
        case .mapPuzzle: "puzzlepiece.fill"
        case .pinDrop: "mappin.and.ellipse"
        case .speedRun: "timer"
        case .wordSearch: "character.magnify"
        }
    }

    public var description: String {
        switch self {
        case .quiz: String(localized: "Flags, capitals, and more", bundle: .module)
        case .mapPuzzle: String(localized: "Name the country the map shows", bundle: .module)
        case .pinDrop: String(localized: "Drop a pin on the named country", bundle: .module)
        case .speedRun: String(localized: "Name all countries, race the clock", bundle: .module)
        case .wordSearch: String(localized: "Find hidden country names", bundle: .module)
        }
    }

    /// A quiz goes by its type, such as Flag Quiz; every other game by its name.
    func displayName(quizType: QuizType) -> String {
        self == .quiz ? quizType.displayName : displayName
    }

    func icon(quizType: QuizType) -> String {
        self == .quiz ? quizType.icon : icon
    }

    /// A race ends the moment one player finishes, such as naming every country or finding every word; the other
    /// games end once everyone has played every round.
    var isRace: Bool {
        switch self {
        case .speedRun, .wordSearch: true
        case .quiz, .mapPuzzle, .pinDrop: false
        }
    }
}
#endif
