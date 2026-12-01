import Geografy_Core_Common
#if !os(tvOS)
import SwiftUI

/// What a multiplayer match plays. Every game the app has is here, so a room can play any of them.
public enum LocalGame: String, CaseIterable, Codable, Identifiable, Sendable {
    case quiz
    case mapPuzzle
    case pinDrop
    case speedRun
    case wordSearch

    public var id: String { rawValue }

    var title: LocalizedStringKey {
        switch self {
        case .quiz: "Quiz"
        case .mapPuzzle: "Map Puzzle"
        case .pinDrop: "Pin Drop"
        case .speedRun: "Speed Run"
        case .wordSearch: "Word Search"
        }
    }

    /// The name as plain text, for a string that names the game among other words.
    var name: String {
        switch self {
        case .quiz: String(localized: "Quiz", bundle: .module)
        case .mapPuzzle: String(localized: "Map Puzzle", bundle: .module)
        case .pinDrop: String(localized: "Pin Drop", bundle: .module)
        case .speedRun: String(localized: "Speed Run", bundle: .module)
        case .wordSearch: String(localized: "Word Search", bundle: .module)
        }
    }

    var systemImage: String {
        switch self {
        case .quiz: "questionmark.bubble.fill"
        case .mapPuzzle: "puzzlepiece.fill"
        case .pinDrop: "mappin.and.ellipse"
        case .speedRun: "timer"
        case .wordSearch: "character.magnify"
        }
    }

    /// A quiz goes by its type, such as Flag Quiz; every other game by its name.
    func title(quizType: QuizType) -> String {
        self == .quiz ? quizType.displayName : name
    }

    func systemImage(quizType: QuizType) -> String {
        self == .quiz ? quizType.icon : systemImage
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
