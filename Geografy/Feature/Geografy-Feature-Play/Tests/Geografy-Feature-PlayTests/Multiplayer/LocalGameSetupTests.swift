import Geografy_Core_Common
@testable import Geografy_Feature_Play
import Testing

@Suite("Multiplayer game setup")
struct LocalGameSetupTests {
    @Test("A Word Search grid reaches every phone in the room letter for letter")
    func wordSearchRoundTrip() throws {
        let puzzle = WordSearchService().makePuzzle(theme: .countries)
        let room = RoomTests.room(config: Self.config(game: .wordSearch), content: .game(.wordSearch(puzzle)))

        let decoded = try RoomTests.roundTrip(room)

        guard case let .game(.wordSearch(received)) = decoded.match?.content else {
            Issue.record("Expected a Word Search match")
            return
        }
        #expect(decoded.config.game == .wordSearch)
        #expect(received.grid == puzzle.grid)
        #expect(received.words.map(\.word) == puzzle.words.map(\.word))
        #expect(received.words.map(\.direction) == puzzle.words.map(\.direction))
    }

    @Test("Map Puzzle rounds ask about different countries, each among its own answers")
    func mapPuzzleRounds() {
        let countries = (0..<12).map { SpeedRunNameIndexTests.makeCountry("C\($0)", "Country \($0)") }

        let rounds = MapPuzzleRules.makeRounds(from: countries, requested: .ten)

        #expect(rounds.count == 10)
        #expect(Set(rounds.map(\.answerCode)).count == 10)
        for round in rounds {
            #expect(round.optionCodes.count == MapPuzzleRules.optionsPerQuestion)
            #expect(round.optionCodes.contains(round.answerCode))
            #expect(Set(round.optionCodes).count == round.optionCodes.count)
        }
    }

    @Test("Speed Run and Word Search are races; the others wait for everyone", arguments: LocalGame.allCases)
    func races(game: LocalGame) {
        #expect(game.isRace == (game == .speedRun || game == .wordSearch))
    }

    @Test("The host's Speed Run map choice reaches every phone in the room", arguments: [true, false])
    func speedRunMapRoundTrip(showsMap: Bool) throws {
        let config = Self.config(game: .speedRun, speedRunShowsMap: showsMap)

        let decoded = try RoomTests.roundTrip(RoomTests.room(config: config, content: .game(.speedRun)))

        guard case .game(.speedRun) = decoded.match?.content else {
            Issue.record("Expected a Speed Run match")
            return
        }
        #expect(decoded.config.speedRunShowsMap == showsMap)
    }

    @Test("The host's Map Puzzle answer mode reaches every phone in the room", arguments: MapPuzzleRules.answerModes)
    func mapPuzzleAnswerModeRoundTrip(answerMode: QuizAnswerMode) throws {
        let config = Self.config(game: .mapPuzzle, mapPuzzleAnswerMode: answerMode)

        let decoded = try RoomTests.roundTrip(RoomTests.room(config: config, content: .game(.mapPuzzle(rounds: []))))

        #expect(decoded.config.mapPuzzleAnswerMode == answerMode)
    }

    static func config(
        game: LocalGame,
        speedRunShowsMap: Bool = false,
        mapPuzzleAnswerMode: QuizAnswerMode = .multipleChoice
    ) -> PeerMessage.MatchConfig {
        PeerMessage.MatchConfig(
            game: game,
            pinDrop: PinDropConfiguration(region: .world),
            quizType: .flagQuiz,
            region: .world,
            difficulty: .easy,
            questionCount: 10,
            comparisonMetric: .population,
            mapPuzzleContinent: nil,
            mapPuzzleQuestionCount: .ten,
            mapPuzzleAnswerMode: mapPuzzleAnswerMode,
            wordSearchTheme: .countries,
            speedRunShowsMap: speedRunShowsMap
        )
    }
}
