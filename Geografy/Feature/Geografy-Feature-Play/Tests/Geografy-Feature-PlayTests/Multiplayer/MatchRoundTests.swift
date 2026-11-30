@testable import Geografy_Feature_Play
import Testing

@Suite("Match rounds")
struct MatchRoundTests {
    @Test(
        "A round goes to whoever got it",
        arguments: [
            (1, 1, MatchRound.Outcome.both),
            (1, nil, .onlyPlayer),
            (0, 1, .onlyOpponent),
            (nil, nil, .neither),
            (0, 0, .neither),
        ] as [(Int?, Int?, MatchRound.Outcome)]
    )
    func outcome(player: Int?, opponent: Int?, expected: MatchRound.Outcome) {
        #expect(Self.round(player: player, opponent: opponent).outcome(comparesPoints: false) == expected)
    }

    @Test(
        "In Pin Drop a round goes to the closer pin, and equal points tie",
        arguments: [
            (900, 400, MatchRound.Outcome.onlyPlayer),
            (100, 700, .onlyOpponent),
            (500, 500, .both),
            (0, 0, .both),
        ] as [(Int?, Int?, MatchRound.Outcome)]
    )
    func pinDropOutcome(player: Int?, opponent: Int?, expected: MatchRound.Outcome) {
        #expect(Self.round(player: player, opponent: opponent).outcome(comparesPoints: true) == expected)
    }

    @Test("Speed Run numbers its rounds by country code, whatever order the list is in")
    func speedRunOrder() {
        let countries = ["FR", "AD", "DE"].map { SpeedRunNameIndexTests.makeCountry($0, $0) }

        #expect(MatchRound.speedRunOrder(of: countries) == ["AD", "DE", "FR"])
        #expect(MatchRound.speedRunOrder(of: countries.reversed()) == ["AD", "DE", "FR"])
    }

    static func round(player: Int?, opponent: Int?) -> MatchRound {
        MatchRound(id: 0, country: nil, title: "Word", playerPoints: player, opponentPoints: opponent)
    }
}
