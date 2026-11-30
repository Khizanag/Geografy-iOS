import Geografy_Core_Common

/// One round of a finished match as both players played it: a question, a puzzle, a pin, a country to name, or a
/// word to find.
struct MatchRound: Identifiable {
    let id: Int
    /// What the round asked about, when it was a country.
    let country: Country?
    /// The country's name, or the word to find.
    let title: String
    /// Points this player scored in it; nil when they never got to it, such as a country they didn't name.
    let playerPoints: Int?
    let opponentPoints: Int?
}

// MARK: - Outcome
extension MatchRound {
    /// Who got the round. In Pin Drop, whose pin was closer, `both` being a tie; elsewhere who got it right, named
    /// it, or found it.
    enum Outcome: CaseIterable {
        case neither
        case onlyPlayer
        case onlyOpponent
        case both
    }

    func outcome(comparesPoints: Bool) -> Outcome {
        let player = playerPoints ?? 0
        let opponent = opponentPoints ?? 0
        if comparesPoints {
            if player > opponent { return .onlyPlayer }
            if opponent > player { return .onlyOpponent }
            return .both
        }
        switch (player > 0, opponent > 0) {
        case (true, true): return .both
        case (true, false): return .onlyPlayer
        case (false, true): return .onlyOpponent
        case (false, false): return .neither
        }
    }

    /// Speed Run's rounds: the region's countries by code, the same order on both phones whatever each one lists.
    static func speedRunOrder(of countries: [Country]) -> [String] {
        countries.map(\.code).sorted()
    }
}
