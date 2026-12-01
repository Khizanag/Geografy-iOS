import Geografy_Core_Common
#if !os(tvOS)
import MultipeerConnectivity

/// A room as nearby phones see it before joining: whose it is, what it plays, how many are in, and whether it's
/// still open. The host advertises it, so the list stays current without anyone connecting.
struct RoomListing: Identifiable {
    /// The room's ID, which a phone that dropped looks for to find its way back.
    let id: UUID
    let hostPeer: MCPeerID
    let game: LocalGame
    let quizType: QuizType
    let playerCount: Int
    /// In the lobby, where new players can join; a room in a match takes back only its own players.
    let isOpen: Bool

    var hostName: String { hostPeer.displayName }
    var title: String { RoomSnapshot.title(hostName: hostName) }
    var gameTitle: String { game.title(quizType: quizType) }
    var gameIcon: String { game.systemImage(quizType: quizType) }
    var isFull: Bool { playerCount >= RoomSnapshot.capacity }
    var canJoin: Bool { isOpen && !isFull }
}

// MARK: - Discovery Info
extension RoomListing {
    private enum Key {
        static let version = "v"
        static let room = "room"
        static let game = "game"
        static let quizType = "quiz"
        static let players = "players"
        static let isOpen = "open"
    }

    /// Reads a room from what its host advertises. Rooms from another version of the app read as nil.
    init?(hostPeer: MCPeerID, discoveryInfo info: [String: String]?) {
        guard let info,
              info[Key.version] == String(RoomHello.currentVersion),
              let id = info[Key.room].flatMap(UUID.init(uuidString:)),
              let game = info[Key.game].flatMap(LocalGame.init(rawValue:)),
              let quizType = info[Key.quizType].flatMap(QuizType.init(rawValue:)),
              let playerCount = info[Key.players].flatMap(Int.init) else { return nil }
        self.id = id
        self.hostPeer = hostPeer
        self.game = game
        self.quizType = quizType
        self.playerCount = playerCount
        self.isOpen = info[Key.isOpen] == "1"
    }

    /// What a host advertises for its room. Kept small: Bonjour carries it in every announcement.
    static func discoveryInfo(for room: RoomSnapshot) -> [String: String] {
        [
            Key.version: String(RoomHello.currentVersion),
            Key.room: room.roomID.uuidString,
            Key.game: room.config.game.rawValue,
            Key.quizType: room.config.quizType.rawValue,
            Key.players: String(room.activePlayers.count),
            Key.isOpen: room.stage == .lobby ? "1" : "0",
        ]
    }
}

// MARK: - Room Title
extension RoomSnapshot {
    /// A room goes by its host's name everywhere: in the nearby list and inside the room.
    static func title(hostName: String) -> String {
        String(localized: "\(hostName)'s Room", bundle: .module)
    }

    var title: String {
        Self.title(hostName: host?.name ?? String(localized: "The Host", bundle: .module))
    }
}
#endif
