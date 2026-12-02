import Geografy_Core_Common
#if !os(tvOS)
import Foundation

/// What phones in a room say to each other. Guests talk only to the host; the host keeps the room and tells everyone
/// in it what changed, so every phone shows the same room.
enum PeerMessage: Codable {
    // MARK: Guest to host
    /// The guest is ready for the host to start.
    case ready
    /// A round played: a question answered or timed out, a pin locked in, a puzzle answered, a word or country found.
    case scored(round: Int, points: Int)
    /// The sender has played every round.
    case finishedRounds
    /// Everything the sender played in this match, sent on reconnecting, since what went out while apart was lost.
    case progress(rounds: [Int: Int], finishedRounds: Bool)
    /// The sender gave up the match: no longer playing, but staying to watch the others finish.
    case givingUp
    /// The sender left the room.
    case leaving

    // MARK: Host to guests
    /// The whole room as the host keeps it. Sent to a phone that joins or comes back, and to everyone on any change.
    case room(RoomSnapshot)
    /// A round someone played, passed on to everyone; too frequent in a race to send the whole room each time.
    case playerScored(player: UUID, round: Int, points: Int)
    /// The host closed the room, or gave up the match, so everyone in it is out.
    case closing(gaveUp: Bool)

    // MARK: Both ways
    /// Sent every second so the link never goes quiet: an idle peer-to-peer link can drop.
    case keepAlive
}

// MARK: - Match Config
extension PeerMessage {
    public struct MatchConfig: Codable {
        public let game: LocalGame
        public let pinDrop: PinDropConfiguration
        public let quizType: QuizType
        public let region: QuizRegion
        public let difficulty: QuizDifficulty
        public let questionCount: Int
        public let comparisonMetric: ComparisonMetric
        /// Nil for the whole world.
        public let mapPuzzleContinent: Country.Continent?
        public let mapPuzzleQuestionCount: QuestionCount
        /// Whether Map Puzzle's names are picked or typed, the same for every phone.
        public let mapPuzzleAnswerMode: QuizAnswerMode
        public let wordSearchTheme: WordSearchTheme
        /// Whether Speed Run shows the map, so every phone races with the same help.
        public let speedRunShowsMap: Bool
    }
}

// MARK: - Encoding
extension PeerMessage {
    public func encode() throws -> Data {
        try JSONEncoder().encode(self)
    }

    public static func decode(from data: Data) throws -> PeerMessage {
        try JSONDecoder().decode(PeerMessage.self, from: data)
    }
}
#endif
