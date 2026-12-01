#if !os(tvOS)
import Foundation
import MultipeerConnectivity

/// A room as its host keeps it and as every phone in it sees it: who's in, the host's settings, and where the match
/// is. Only the host changes it; a guest takes each copy the host sends, so joining, coming back after a drop, and
/// any change in between all arrive the same way.
struct RoomSnapshot: Codable {
    let roomID: UUID
    let hostID: UUID
    /// The host first, then everyone else in the order they joined.
    var players: [RoomPlayer]
    var config: PeerMessage.MatchConfig
    var stage: RoomStage
    /// The match being played or just played; nil in the lobby.
    var match: MatchSnapshot?
}

/// Someone in a room.
struct RoomPlayer: Codable, Equatable, Identifiable {
    /// The player's own phone's ID, the same every time they join, so a phone back after a drop gets its seat back.
    let id: UUID
    var name: String
    var isReady: Bool
    /// False while their phone is out of reach. The room keeps their seat for a minute.
    var isConnected: Bool
    /// Gave up the match, or was gone too long: still on its result, no longer playing.
    var hasLeft: Bool
}

/// Where a room is, from picking a game to its result.
enum RoomStage: String, Codable {
    case lobby
    case countdown
    case playing
    case finished
}

/// A match in a room: what it plays and how everyone is doing.
struct MatchSnapshot: Codable {
    /// New for every match, so a phone builds the questions or the grid once per match.
    let id: UUID
    let content: MatchContent
    /// The quiz question everyone is on.
    var questionIndex: Int
    /// Each player's points by round. A round missing hasn't been played yet.
    var points: [UUID: [Int: Int]]
    /// Players who have played every round.
    var finishedPlayers: Set<UUID>
}

/// What the host picked for a match, so every phone plays exactly the same game.
enum MatchContent: Codable {
    case quiz([SerializableQuestion])
    case game(LocalGameSetup)
}

// MARK: - Capacity
extension RoomSnapshot {
    /// As many phones as one Multipeer session holds, the host's included.
    static let capacity = kMCSessionMaximumNumberOfPeers
}

// MARK: - Players
extension RoomSnapshot {
    var host: RoomPlayer? {
        players.first { $0.id == hostID }
    }

    /// Everyone still playing. In the lobby that's everyone; in a match, those who haven't left it.
    var activePlayers: [RoomPlayer] {
        players.filter { !$0.hasLeft }
    }

    /// Players whose phone dropped and who still have their seat.
    var reconnectingPlayers: [RoomPlayer] {
        activePlayers.filter { !$0.isConnected }
    }

    var isInMatch: Bool {
        stage == .countdown || stage == .playing
    }

    /// A match waits for everyone who dropped, so nobody plays while someone can't.
    var isPaused: Bool {
        isInMatch && !reconnectingPlayers.isEmpty
    }

    /// The host can start once someone else is here and every guest here is ready.
    var canStart: Bool {
        let present = players.filter(\.isConnected)
        return present.count >= 2 && present.allSatisfy { $0.id == hostID || $0.isReady }
    }

    /// Whether the host lets a phone in: a player coming back to a seat they still have, or someone new while the
    /// lobby has room.
    func admits(_ hello: RoomHello) -> Bool {
        guard hello.roomID == roomID, hello.version == RoomHello.currentVersion else { return false }
        if let seat = players.first(where: { $0.id == hello.playerID }) {
            return !seat.hasLeft
        }
        return stage == .lobby && players.count < Self.capacity
    }
}

// MARK: - Scores
extension RoomSnapshot {
    func score(of player: UUID) -> Int {
        match?.points[player]?.values.reduce(0, +) ?? 0
    }

    func hasScored(_ player: UUID, round: Int) -> Bool {
        match?.points[player]?[round] != nil
    }

    func hasFinished(_ player: UUID) -> Bool {
        match?.finishedPlayers.contains(player) ?? false
    }

    /// Everyone still playing has played the round, so the quiz can move on.
    func everyoneScored(round: Int) -> Bool {
        activePlayers.allSatisfy { hasScored($0.id, round: round) }
    }

    /// A race ends as soon as anyone finishes; the other games once everyone still playing has.
    func isMatchOver(isRace: Bool) -> Bool {
        let active = activePlayers
        return isRace
            ? active.contains { hasFinished($0.id) }
            : active.allSatisfy { hasFinished($0.id) }
    }

    /// Everyone who played the match, best score first, as `player` sees it. Players on the same score share a place,
    /// and the next place skips past them.
    func standings(for player: UUID) -> [MatchStanding] {
        let sorted = players.sorted { score(of: $0.id) > score(of: $1.id) }
        return sorted.map { entry in
            let entryScore = score(of: entry.id)
            return MatchStanding(
                id: entry.id,
                name: entry.name,
                score: entryScore,
                place: 1 + sorted.count(where: { score(of: $0.id) > entryScore }),
                isPlayer: entry.id == player,
                hasLeft: entry.hasLeft
            )
        }
    }
}
#endif
