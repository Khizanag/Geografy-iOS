import Geografy_Core_Common
#if !os(tvOS)
import Foundation

// MARK: - Match Setup
/// What the host's setup holds, and how the other player is doing, as each game's screen reads it.
extension LocalMultiplayerCoordinator {
    var opponentName: String {
        opponent?.displayName ?? String(localized: "Opponent", bundle: .module)
    }

    func hasOpponentScored(round: Int) -> Bool {
        opponentRoundPoints[round] != nil
    }

    /// The countries to find in Pin Drop, in order.
    var pinDropCountryCodes: [String] {
        guard case .pinDrop(let codes) = gameSetup else { return [] }
        return codes
    }

    var mapPuzzleRounds: [MapPuzzleRound] {
        guard case .mapPuzzle(let rounds) = gameSetup else { return [] }
        return rounds
    }

    /// Every country a Speed Run in the match's region asks for.
    var speedRunCountryCount: Int {
        activeRegion.filter(countryDataService.countries).count
    }

    var wordSearchPuzzle: WordSearchPuzzle? {
        guard case .wordSearch(let puzzle) = gameSetup else { return nil }
        return puzzle
    }
}

// MARK: - Rounds
/// The finished match, round by round, for the result screen's who-got-what lists.
extension LocalMultiplayerCoordinator {
    var matchRounds: [MatchRound] {
        switch activeGame {
        case .quiz: quizRounds
        case .mapPuzzle: countryRounds(mapPuzzleRounds.map(\.answerCode))
        case .pinDrop: countryRounds(pinDropCountryCodes)
        case .speedRun: countryRounds(MatchRound.speedRunOrder(of: activeRegion.filter(countryDataService.countries)))
        case .wordSearch: wordRounds
        }
    }
}

private extension LocalMultiplayerCoordinator {
    /// A question nobody answered in time counts as missed.
    var quizRounds: [MatchRound] {
        questions.enumerated().map { index, question in
            MatchRound(
                id: index,
                country: question.correctCountry,
                title: question.correctCountry.name,
                playerPoints: playerAnswers[index]?.optionID == question.correctOptionID ? 1 : 0,
                opponentPoints: opponentAnswers[index]?.optionID == question.correctOptionID ? 1 : 0
            )
        }
    }

    func countryRounds(_ codes: [String]) -> [MatchRound] {
        codes.enumerated().compactMap { index, code in
            guard let country = countryDataService.country(for: code) else { return nil }
            return MatchRound(
                id: index,
                country: country,
                title: country.name,
                playerPoints: playerRoundPoints[index],
                opponentPoints: opponentRoundPoints[index]
            )
        }
    }

    var wordRounds: [MatchRound] {
        (wordSearchPuzzle?.words ?? []).enumerated().map { index, word in
            MatchRound(
                id: index,
                country: nil,
                title: word.word,
                playerPoints: playerRoundPoints[index],
                opponentPoints: opponentRoundPoints[index]
            )
        }
    }
}
#endif
