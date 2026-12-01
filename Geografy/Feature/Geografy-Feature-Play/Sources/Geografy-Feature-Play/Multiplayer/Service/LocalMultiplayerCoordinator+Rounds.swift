import Geografy_Core_Common
#if !os(tvOS)
import Foundation

// MARK: - Match Setup
/// What the host's setup holds, as each game's screen reads it.
extension LocalMultiplayerCoordinator {
    var playerScore: Int {
        room?.score(of: playerID) ?? 0
    }

    /// The countries to find in Pin Drop, in order.
    var pinDropCountryCodes: [String] {
        guard case .game(.pinDrop(let codes)) = room?.match?.content else { return [] }
        return codes
    }

    var mapPuzzleRounds: [MapPuzzleRound] {
        guard case .game(.mapPuzzle(let rounds)) = room?.match?.content else { return [] }
        return rounds
    }

    /// Every country a Speed Run in the match's region asks for.
    var speedRunCountryCount: Int {
        activeRegion.filter(countryDataService.countries).count
    }

    var wordSearchPuzzle: WordSearchPuzzle? {
        guard case .game(.wordSearch(let puzzle)) = room?.match?.content else { return nil }
        return puzzle
    }

    /// How many rounds the match has, for scores read as a share of them.
    var roundCount: Int {
        switch activeGame {
        case .quiz: questions.count
        case .mapPuzzle: mapPuzzleRounds.count
        case .pinDrop: pinDropCountryCodes.count
        case .speedRun: speedRunCountryCount
        case .wordSearch: wordSearchPuzzle?.words.count ?? 0
        }
    }
}

// MARK: - Standings
extension LocalMultiplayerCoordinator {
    /// Everyone who played the match, best score first. Players on the same score share a place.
    var standings: [MatchStanding] {
        room?.standings(for: playerID) ?? []
    }
}

// MARK: - Rounds
/// The finished match, round by round, for the result's who-got-what lists.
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
    func points(inRound round: Int) -> [UUID: Int] {
        (room?.match?.points ?? [:]).compactMapValues { $0[round] }
    }

    var quizRounds: [MatchRound] {
        questions.enumerated().map { index, question in
            MatchRound(
                id: index,
                country: question.correctCountry,
                title: question.correctCountry.name,
                points: points(inRound: index)
            )
        }
    }

    func countryRounds(_ codes: [String]) -> [MatchRound] {
        codes.enumerated().compactMap { index, code in
            guard let country = countryDataService.country(for: code) else { return nil }
            return MatchRound(id: index, country: country, title: country.name, points: points(inRound: index))
        }
    }

    var wordRounds: [MatchRound] {
        (wordSearchPuzzle?.words ?? []).enumerated().map { index, word in
            MatchRound(id: index, country: nil, title: word.word, points: points(inRound: index))
        }
    }
}
#endif
