import Foundation
import Geografy_Core_Common

/// One round of a finished match as everyone played it: a question, a puzzle, a pin, a country to name, or a word to
/// find.
struct MatchRound: Identifiable {
    let id: Int
    /// What the round asked about, when it was a country.
    let country: Country?
    /// The country's name, or the word to find.
    let title: String
    /// Each player's points in it. A player missing never got to it, such as a country they didn't name.
    let points: [UUID: Int]
}

// MARK: - Outcome
extension MatchRound {
    /// Who got the round, seen from one player's side. In Pin Drop, whose pin was closest; a tie at the top counts as
    /// everyone who shares it.
    enum Outcome: CaseIterable {
        case nobody
        case onlyPlayer
        case playerAndOthers
        case othersOnly
        case everyone
    }

    func outcome(for player: UUID, among players: [UUID], comparesPoints: Bool) -> Outcome {
        let winners = winners(among: players, comparesPoints: comparesPoints)
        if winners.isEmpty { return .nobody }
        if winners.count == players.count { return .everyone }
        if winners == [player] { return .onlyPlayer }
        return winners.contains(player) ? .playerAndOthers : .othersOnly
    }

    /// Who got it, in the players' order: everyone who scored, or in Pin Drop, every pin as close as the closest.
    func winners(among players: [UUID], comparesPoints: Bool) -> [UUID] {
        guard comparesPoints else {
            return players.filter { (points[$0] ?? 0) > 0 }
        }
        let best = players.map { points[$0] ?? 0 }.max() ?? 0
        return players.filter { (points[$0] ?? 0) == best }
    }

    /// Speed Run's rounds: the region's countries by code, the same order on every phone whatever each one lists.
    static func speedRunOrder(of countries: [Country]) -> [String] {
        countries.map(\.code).sorted()
    }
}
