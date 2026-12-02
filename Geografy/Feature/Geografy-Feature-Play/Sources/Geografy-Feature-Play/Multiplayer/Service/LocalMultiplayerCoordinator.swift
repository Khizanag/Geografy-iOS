import Geografy_Core_Common
#if !os(tvOS)
import Geografy_Core_Map
import Geografy_Core_Service
import MultipeerConnectivity
import SwiftUI

/// One phone's side of Multiplayer: the rooms nearby, the room it's in, and the match there. A host keeps the room
/// and decides everything in it; a guest shows the room the host sends and reports what its player does. Joining and
/// coming back after a drop are the same knock on the room's door, so every stage recovers the same way.
@MainActor
@Observable
public final class LocalMultiplayerCoordinator {
    let transport: MultipeerRoomTransport
    /// This phone's player, the same in every room, so a phone back after a drop gets its seat back.
    let playerID: UUID
    /// The name everyone else sees.
    var playerName: String {
        didSet { transport.displayName = playerName }
    }

    var state: LocalMatchState = .idle
    var isHost = false
    /// The room this phone is in, as the host keeps it; a guest's copy is the host's latest.
    var room: RoomSnapshot?
    /// The room a guest is knocking on, until the host lets it in.
    var joiningRoom: RoomListing?
    /// A room a guest couldn't reach, to say so under the list.
    var unreachableRoomName: String?
    /// This guest's link to its room dropped: its game waits while it finds the room again.
    var isReconnecting = false
    var ending: LocalMatchEnding?
    /// The quiz's questions, built once per match.
    var questions: [QuizQuestion] = []

    public var quizType: QuizType = .flagQuiz { didSet { shareSettings() } }
    public var region: QuizRegion = .world { didSet { shareSettings() } }
    public var difficulty: QuizDifficulty = .easy { didSet { shareSettings() } }
    public var questionCount: QuestionCount = .ten { didSet { shareSettings() } }
    public var comparisonMetric: ComparisonMetric = .population { didSet { shareSettings() } }
    public var game: LocalGame = .quiz { didSet { shareSettings() } }
    public var pinDropConfiguration = PinDropConfiguration(region: .world) { didSet { shareSettings() } }
    /// Nil for the whole world.
    var mapPuzzleContinent: Country.Continent? { didSet { shareSettings() } }
    var mapPuzzleQuestionCount: QuestionCount = .ten { didSet { shareSettings() } }
    var mapPuzzleAnswerMode: QuizAnswerMode = .multipleChoice { didSet { shareSettings() } }
    var wordSearchTheme: WordSearchTheme = .countries { didSet { shareSettings() } }
    /// Starts from the host's own Speed Run choice.
    var speedRunShowsMap = UserDefaults.standard.bool(forKey: SpeedRunMap.storageKey) { didSet { shareSettings() } }

    let countryDataService: CountryDataService
    let geoJSONCache: GeoJSONCache

    // MARK: Own progress
    /// This player's rounds in the match: its own truth, laid over each copy of the room a guest gets.
    var ownRounds: [Int: Int] = [:]
    var hasFinishedRounds = false
    /// This player gave up the match: it watches the others finish from its result.
    var hasGivenUp = false
    /// A guest's I'm Ready, kept until the host's copy of the room says so too.
    var hasSentReady = false
    var builtMatchID: UUID?

    // MARK: Host
    /// Which phone sits in which seat. A player back after a drop comes in on a new phone identity.
    var seats: [MCPeerID: UUID] = [:]
    /// Seats kept for players who dropped, each released after a minute.
    var seatTimers: [UUID: Task<Void, Never>] = [:]

    // MARK: Tasks
    var countdownTask: Task<Void, Never>?
    var advanceTask: Task<Void, Never>?
    var startTask: Task<Void, Never>?
    var questionTimerTask: Task<Void, Never>?
    var reconnectTask: Task<Void, Never>?
    var retryTask: Task<Void, Never>?
    var joinAttempts = 0
    var lastMoment: RoomMoment?

    public init(playerName: String, countryDataService: CountryDataService, geoJSONCache: GeoJSONCache) {
        self.playerID = Self.storedPlayerID()
        self.playerName = playerName
        self.transport = MultipeerRoomTransport(displayName: playerName)
        self.countryDataService = countryDataService
        self.geoJSONCache = geoJSONCache
        transport.onEvent = { [weak self] event in
            self?.handle(event)
        }
        transport.admits = { [weak self] hello in
            self?.room?.admits(hello) ?? false
        }
    }
}

// MARK: - Constants
extension LocalMultiplayerCoordinator {
    static let joinAttemptLimit = 3
    /// How long a room keeps the seat of a player whose phone dropped, and how long that phone keeps looking.
    static let reconnectWindow = Duration.seconds(60)
    private static let playerIDKey = "multiplayer.playerID"

    static func storedPlayerID() -> UUID {
        if let stored = UserDefaults.standard.string(forKey: playerIDKey).flatMap(UUID.init(uuidString:)) {
            return stored
        }
        let created = UUID()
        UserDefaults.standard.set(created.uuidString, forKey: playerIDKey)
        return created
    }
}

// MARK: - Rooms
extension LocalMultiplayerCoordinator {
    public func browseRooms() {
        transport.browseRooms()
    }

    /// Opens a room with this player as its host, on the game and settings picked so far.
    public func openRoom() {
        resetRoom()
        isHost = true
        let host = RoomPlayer(id: playerID, name: playerName, isReady: true, isConnected: true, hasLeft: false)
        let opened = RoomSnapshot(
            roomID: UUID(),
            hostID: playerID,
            players: [host],
            config: currentConfig,
            stage: .lobby,
            match: nil
        )
        room = opened
        transport.stopBrowsingRooms()
        transport.openRoom(advertising: RoomListing.discoveryInfo(for: opened))
        roomChanged()
    }

    func join(_ listing: RoomListing) {
        guard joiningRoom == nil, listing.canJoin else { return }
        resetRoom()
        isHost = false
        joiningRoom = listing
        unreachableRoomName = nil
        joinAttempts = 1
        transport.stopBrowsingRooms()
        knock(on: listing.id)
    }

    /// Leaves the room, the match, or its result, and goes back to the rooms nearby. Everyone else hears why.
    public func leave() {
        if isHost {
            transport.send(.closing(gaveUp: false), to: connectedPeers)
        } else {
            transport.sendToHost(.leaving)
        }
        transport.close()
        resetRoom()
        isHost = false
        syncState()
        transport.browseRooms()
    }

    /// Back from the background, where iOS stops looking for other phones.
    public func sceneBecameActive() {
        transport.resume()
        guard isReconnecting, let room else { return }
        retryTask?.cancel()
        knock(on: room.roomID)
    }
}

// MARK: - Playing
extension LocalMultiplayerCoordinator {
    public func markReady() {
        guard !isHost, room?.stage == .lobby, !hasSentReady else { return }
        hasSentReady = true
        updatePlayer(playerID) { $0.isReady = true }
        transport.sendToHost(.ready)
    }

    public func submitAnswer(optionID: UUID) {
        let index = questionIndex
        guard questions.indices.contains(index) else { return }
        record(round: index, points: questions[index].correctOptionID == optionID ? 1 : 0)
    }

    /// Stops playing for this player. Its score so far stands, the match goes on for everyone else, and this phone
    /// shows the standings as they change until the match ends.
    public func giveUp() {
        guard room?.isInMatch == true, !hasGivenUp else { return }
        hasGivenUp = true
        questionTimerTask?.cancel()
        if isHost {
            hostGiveUp(playerID)
        } else {
            room?.match?.gaveUpPlayers.insert(playerID)
            roomChanged()
            transport.sendToHost(.givingUp)
        }
    }

    /// Plays a round for this player, once: kept as its own, and reported to the host or, on the host, to everyone.
    func record(round: Int, points: Int) {
        guard room?.stage == .playing, room?.match != nil, !hasGivenUp, ownRounds[round] == nil else { return }
        ownRounds[round] = points
        if round == questionIndex {
            questionTimerTask?.cancel()
        }
        if isHost {
            hostApplyScore(player: playerID, round: round, points: points)
        } else {
            setPoints(points, player: playerID, round: round)
            transport.sendToHost(.scored(round: round, points: points))
        }
    }
}

// MARK: - LocalMatch
extension LocalMultiplayerCoordinator: LocalMatch {
    var rivals: [MatchRival] {
        guard let room else { return [] }
        return room.activePlayers.filter { $0.id != playerID }.map { player in
            MatchRival(
                id: player.id,
                name: player.name,
                score: room.score(of: player.id),
                scoredRounds: Set(room.match?.points[player.id]?.keys.map { $0 } ?? []),
                hasFinished: room.hasFinished(player.id),
                hasGivenUp: room.hasGivenUp(player.id)
            )
        }
    }

    var isPaused: Bool {
        isReconnecting || (room?.isPaused ?? false)
    }

    func didScore(round: Int, points: Int) {
        record(round: round, points: points)
    }

    func didFinishRounds() {
        guard room?.stage == .playing, !hasFinishedRounds, !hasGivenUp else { return }
        hasFinishedRounds = true
        if isHost {
            hostMarkFinished(playerID)
        } else {
            room?.match?.finishedPlayers.insert(playerID)
            transport.sendToHost(.finishedRounds)
        }
    }
}

// MARK: - Events
private extension LocalMultiplayerCoordinator {
    func handle(_ event: MultipeerRoomTransport.Event) {
        switch event {
        case let .connected(peer, hello):
            if isHost {
                hostSeat(peer, hello: hello)
            } else {
                guestConnected()
            }
        case .disconnected(let peer):
            if isHost {
                hostUnseat(peer)
            } else {
                guestLinkLost()
            }
        case let .received(message, peer):
            if isHost {
                hostReceive(message, from: peer)
            } else {
                guestReceive(message)
            }
        case .attemptFailed:
            guestAttemptFailed()
        }
    }
}

// MARK: - Hashable
/// A room's coordinator is the room, so a route can carry it to the match's full-screen cover.
extension LocalMultiplayerCoordinator: Hashable {
    nonisolated public static func == (lhs: LocalMultiplayerCoordinator, rhs: LocalMultiplayerCoordinator) -> Bool {
        lhs === rhs
    }

    nonisolated public func hash(into hasher: inout Hasher) {
        hasher.combine(ObjectIdentifier(self))
    }
}
#endif
