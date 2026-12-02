import Geografy_Core_Common
#if !os(tvOS)

/// A game and its settings, chosen on the game's own setup page, that a match hosted from there starts with.
enum LocalMatchPreset: Hashable {
    case quiz(
        type: QuizType,
        region: QuizRegion,
        difficulty: QuizDifficulty,
        count: QuestionCount,
        metric: ComparisonMetric
    )
    /// Nil for the whole world.
    case mapPuzzle(continent: Country.Continent?, count: QuestionCount, answerMode: QuizAnswerMode)
    case pinDrop(PinDropConfiguration)
    case speedRun(region: QuizRegion, showsMap: Bool)
    case wordSearch(WordSearchTheme)

    var game: LocalGame {
        switch self {
        case .quiz: .quiz
        case .mapPuzzle: .mapPuzzle
        case .pinDrop: .pinDrop
        case .speedRun: .speedRun
        case .wordSearch: .wordSearch
        }
    }
}
#endif
