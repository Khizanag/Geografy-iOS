import Geografy_Core_Common
#if !os(tvOS)
import Foundation

// MARK: - Active Settings
/// What the match plays with: the host's own choices, or the settings the host sent, never the guest's own.
extension LocalMultiplayerCoordinator {
    var activeGame: LocalGame {
        isHost ? game : room?.config.game ?? game
    }

    var activePinDropConfiguration: PinDropConfiguration {
        isHost ? pinDropConfiguration : room?.config.pinDrop ?? pinDropConfiguration
    }

    /// The quiz being played: the host's own choice, or the settings the host sent.
    var activeQuizType: QuizType {
        isHost ? quizType : room?.config.quizType ?? quizType
    }

    var activeDifficulty: QuizDifficulty {
        isHost ? difficulty : room?.config.difficulty ?? difficulty
    }

    /// The quiz's region, which a Speed Run races through too.
    var activeRegion: QuizRegion {
        isHost ? region : room?.config.region ?? region
    }

    /// A guest plays with the host's choice, never its own.
    var activeSpeedRunShowsMap: Bool {
        isHost ? speedRunShowsMap : room?.config.speedRunShowsMap ?? speedRunShowsMap
    }

    var activeMapPuzzleContinent: Country.Continent? {
        isHost ? mapPuzzleContinent : room?.config.mapPuzzleContinent
    }

    var activeMapPuzzleAnswerMode: QuizAnswerMode {
        isHost ? mapPuzzleAnswerMode : room?.config.mapPuzzleAnswerMode ?? mapPuzzleAnswerMode
    }
}

// MARK: - Preset
extension LocalMultiplayerCoordinator {
    /// Starts the host's lobby on the game and settings picked on that game's setup page.
    func apply(_ preset: LocalMatchPreset) {
        game = preset.game
        switch preset {
        case let .quiz(type, region, difficulty, count, metric):
            quizType = type
            self.region = region
            self.difficulty = difficulty
            questionCount = count
            comparisonMetric = metric
        case let .mapPuzzle(continent, count, answerMode):
            mapPuzzleContinent = continent
            mapPuzzleQuestionCount = count
            mapPuzzleAnswerMode = answerMode
        case .pinDrop(let configuration):
            pinDropConfiguration = configuration
        case let .speedRun(region, showsMap):
            self.region = region
            speedRunShowsMap = showsMap
        case .wordSearch(let theme):
            wordSearchTheme = theme
        }
    }
}

// MARK: - Settings Snapshot
extension LocalMultiplayerCoordinator {
    /// The host's settings as they travel to everyone in the room.
    var currentConfig: PeerMessage.MatchConfig {
        PeerMessage.MatchConfig(
            game: game,
            pinDrop: pinDropConfiguration,
            quizType: quizType,
            region: region,
            difficulty: difficulty,
            questionCount: questionCount.rawValue,
            comparisonMetric: comparisonMetric,
            mapPuzzleContinent: mapPuzzleContinent,
            mapPuzzleQuestionCount: mapPuzzleQuestionCount,
            mapPuzzleAnswerMode: mapPuzzleAnswerMode,
            wordSearchTheme: wordSearchTheme,
            speedRunShowsMap: speedRunShowsMap
        )
    }
}
#endif
