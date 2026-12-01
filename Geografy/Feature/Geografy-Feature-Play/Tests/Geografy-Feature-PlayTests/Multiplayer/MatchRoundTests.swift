import Foundation
@testable import Geografy_Feature_Play
import Testing

@Suite("Match rounds")
struct MatchRoundTests {
    static let you = UUID()
    static let ana = UUID()
    static let nika = UUID()
    static let players = [you, ana, nika]

    @Test(
        "A round goes to whoever got it, seen from this player's side",
        arguments: [
            ([1, 1, 1], MatchRound.Outcome.everyone),
            ([1, nil, 0], .onlyPlayer),
            ([1, 1, nil], .playerAndOthers),
            ([0, 1, nil], .othersOnly),
            ([nil, nil, nil], .nobody),
            ([0, 0, 0], .nobody),
        ] as [([Int?], MatchRound.Outcome)]
    )
    func outcome(points: [Int?], expected: MatchRound.Outcome) {
        let round = Self.round(points)

        #expect(round.outcome(for: Self.you, among: Self.players, comparesPoints: false) == expected)
    }

    @Test(
        "In Pin Drop a round goes to the closest pin, and pins as close share it",
        arguments: [
            ([900, 400, 100], MatchRound.Outcome.onlyPlayer),
            ([100, 700, 300], .othersOnly),
            ([500, 500, 200], .playerAndOthers),
            ([500, 500, 500], .everyone),
            ([0, 0, 0], .everyone),
        ] as [([Int?], MatchRound.Outcome)]
    )
    func pinDropOutcome(points: [Int?], expected: MatchRound.Outcome) {
        let round = Self.round(points)

        #expect(round.outcome(for: Self.you, among: Self.players, comparesPoints: true) == expected)
    }

    @Test("Two players read the same as before: both, only you, only them, or neither")
    func pair() {
        let pair = [Self.you, Self.ana]

        #expect(Self.round([1, 1]).outcome(for: Self.you, among: pair, comparesPoints: false) == .everyone)
        #expect(Self.round([0, 1]).outcome(for: Self.you, among: pair, comparesPoints: false) == .othersOnly)
        #expect(Self.round([nil, 0]).outcome(for: Self.you, among: pair, comparesPoints: false) == .nobody)
    }

    @Test("Winners come in the players' order")
    func winnersOrder() {
        let round = Self.round([0, 1, 1])

        #expect(round.winners(among: Self.players, comparesPoints: false) == [Self.ana, Self.nika])
    }

    @Test("Speed Run numbers its rounds by country code, whatever order the list is in")
    func speedRunOrder() {
        let countries = ["FR", "AD", "DE"].map { SpeedRunNameIndexTests.makeCountry($0, $0) }

        #expect(MatchRound.speedRunOrder(of: countries) == ["AD", "DE", "FR"])
        #expect(MatchRound.speedRunOrder(of: countries.reversed()) == ["AD", "DE", "FR"])
    }

    /// Points in the players' order; nil for a player who never got to the round.
    static func round(_ points: [Int?]) -> MatchRound {
        let byPlayer = zip(players, points).compactMap { player, points in points.map { (player, $0) } }
        return MatchRound(id: 0, country: nil, title: "Word", points: Dictionary(uniqueKeysWithValues: byPlayer))
    }
}
