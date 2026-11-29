import Geografy_Core_Common
#if !os(tvOS)
import Foundation

// MARK: - Active Settings
/// What the match plays with: the host's own choices, or the settings the host sent, never the guest's own.
extension LocalMultiplayerCoordinator {
    var activeGame: LocalGame {
        isHost ? game : matchConfig?.game ?? game
    }

    var activePinDropConfiguration: PinDropConfiguration {
        isHost ? pinDropConfiguration : matchConfig?.pinDrop ?? pinDropConfiguration
    }

    /// The quiz being played: the host's own choice, or the settings the host sent.
    var activeQuizType: QuizType {
        isHost ? quizType : matchConfig?.quizType ?? quizType
    }

    var activeDifficulty: QuizDifficulty {
        isHost ? difficulty : matchConfig?.difficulty ?? difficulty
    }

    /// The quiz's region, which a Speed Run races through too.
    var activeRegion: QuizRegion {
        isHost ? region : matchConfig?.region ?? region
    }

    /// The guest plays with the host's choice, never its own.
    var activeSpeedRunShowsMap: Bool {
        isHost ? speedRunShowsMap : matchConfig?.speedRunShowsMap ?? speedRunShowsMap
    }

    var activeMapPuzzleContinent: Country.Continent? {
        isHost ? mapPuzzleContinent : matchConfig?.mapPuzzleContinent
    }
}
#endif
