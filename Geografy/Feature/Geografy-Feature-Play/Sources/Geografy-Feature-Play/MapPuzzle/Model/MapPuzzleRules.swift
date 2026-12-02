import Geografy_Core_Common

/// How a Map Puzzle round is sized, shared by the setup screen's facts and the game itself.
enum MapPuzzleRules {
    static let optionsPerQuestion = 4
    static let estimatedSecondsPerQuestion = 12
    /// Picking the name from a few, or typing it.
    static let answerModes: [QuizAnswerMode] = [.multipleChoice, .typing]
}

// MARK: - Typed Answers
extension MapPuzzleRules {
    /// Whether a typed answer names `country`, by its name or a name it's commonly typed as.
    static func accepts(_ input: String, for country: Country) -> Bool {
        QuizSession.matches(input, anyOf: SpeedRunNameIndex.names(of: country))
    }
}

// MARK: - Round Size
extension MapPuzzleRules {
    /// The region's countries, as every game has them, that the puzzle's map draws.
    static func countries(
        in continent: Country.Continent?,
        from countries: [Country],
        drawn: Set<String>
    ) -> [Country] {
        QuizRegion(continent: continent).filter(countries).filter { drawn.contains($0.code) }
    }

    /// A region needs enough countries to fill every option of a question.
    static func isPlayable(countryCount: Int) -> Bool {
        countryCount >= optionsPerQuestion
    }

    /// The rounds the player chose, or every country in a region with fewer; none in a region too small to play.
    static func questionCount(requested: QuestionCount, countryCount: Int) -> Int {
        guard isPlayable(countryCount: countryCount) else { return 0 }
        return min(requested.rawValue, countryCount)
    }

    /// Rounded up to whole minutes, so a short round still reads as "1 min" rather than "0 min".
    static func estimatedMinutes(forQuestionCount questionCount: Int) -> Int {
        guard questionCount > 0 else { return 0 }
        let seconds = questionCount * estimatedSecondsPerQuestion
        return (seconds + 59) / 60
    }
}
