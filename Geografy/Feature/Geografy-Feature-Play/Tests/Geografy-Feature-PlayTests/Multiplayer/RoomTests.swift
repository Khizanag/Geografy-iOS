import Foundation
@testable import Geografy_Feature_Play
import MultipeerConnectivity
import Testing

@Suite("Multiplayer rooms")
struct RoomTests {
    static let host = UUID()
    static let guest = UUID()
    static let third = UUID()
    static let roomID = UUID()

    // MARK: - Joining
    @Test("Someone new gets in while the lobby has room")
    func admitsNewcomer() {
        #expect(Self.room().admits(Self.hello(UUID())))
    }

    @Test("Someone new can't join a match already under way")
    func refusesNewcomerMidMatch() {
        #expect(!Self.room(stage: .playing).admits(Self.hello(UUID())))
    }

    @Test("A player back after a drop gets their seat back, even mid-match")
    func admitsReturningPlayer() {
        let room = Self.room(stage: .playing, players: Self.players(guestConnected: false))

        #expect(room.admits(Self.hello(Self.guest)))
    }

    @Test("A player who left the match can't come back to it")
    func refusesPlayerWhoLeft() {
        var players = Self.players()
        players[1].hasLeft = true

        #expect(!Self.room(stage: .playing, players: players).admits(Self.hello(Self.guest)))
    }

    @Test("A knock for another room, or from another version of the app, is refused")
    func refusesWrongRoomOrVersion() {
        let room = Self.room()
        let otherRoom = RoomHello(roomID: UUID(), playerID: UUID(), name: "Nika")
        let otherVersion = RoomHello(
            version: RoomHello.currentVersion - 1,
            roomID: Self.roomID,
            playerID: UUID(),
            name: "Nika"
        )

        #expect(!room.admits(otherRoom))
        #expect(!room.admits(otherVersion))
    }

    @Test("A full room takes nobody new")
    func refusesWhenFull() {
        let players = (0..<RoomSnapshot.capacity).map { Self.player(UUID(), "Player \($0)") }

        #expect(!Self.room(players: players).admits(Self.hello(UUID())))
    }

    @Test("Up to 8 phones fit in a room, the host's included")
    func capacity() {
        #expect(RoomSnapshot.capacity == 8)
    }

    // MARK: - Starting
    @Test("The host can't start alone")
    func cannotStartAlone() {
        #expect(!Self.room(players: [Self.player(Self.host, "Giga", isReady: false)]).canStart)
    }

    @Test("The host starts once every guest here is ready, without waiting on a dropped one")
    func canStartWhenReady() {
        var players = Self.players()
        #expect(Self.room(players: players).canStart)

        players[1].isReady = false
        #expect(!Self.room(players: players).canStart)

        players[1].isConnected = false
        #expect(Self.room(players: players).canStart)
    }

    // MARK: - Pausing
    @Test("A match pauses for everyone while a phone is out of reach")
    func pausesForDrop() {
        let players = Self.players(guestConnected: false)

        #expect(Self.room(stage: .playing, players: players).isPaused)
        #expect(Self.room(stage: .countdown, players: players).isPaused)
        #expect(!Self.room(stage: .lobby, players: players).isPaused)
        #expect(!Self.room(stage: .finished, players: players).isPaused)
    }

    @Test("Once the host continues without a player, the match no longer waits for them")
    func continuesWithout() {
        var players = Self.players(guestConnected: false)
        players[1].hasLeft = true

        #expect(!Self.room(stage: .playing, players: players).isPaused)
    }

    // MARK: - Progress
    @Test("A quiz moves on once everyone still playing has answered")
    func everyoneScored() {
        var room = Self.room(stage: .playing, points: [Self.host: [0: 1], Self.guest: [0: 0]])
        #expect(!room.everyoneScored(round: 0))

        room.match?.points[Self.third] = [0: 1]
        #expect(room.everyoneScored(round: 0))

        room.match?.points[Self.third] = nil
        room.players[2].hasLeft = true
        #expect(room.everyoneScored(round: 0))
    }

    @Test("A race ends when anyone finishes; the other games when everyone still playing has")
    func matchOver() {
        var room = Self.room(stage: .playing)
        room.match?.finishedPlayers = [Self.guest]
        #expect(room.isMatchOver(isRace: true))
        #expect(!room.isMatchOver(isRace: false))

        room.match?.finishedPlayers = [Self.host, Self.guest]
        room.players[2].hasLeft = true
        #expect(room.isMatchOver(isRace: false))
    }

    @Test("Equal scores share a place, and the next place skips past them")
    func standings() {
        let room = Self.room(
            stage: .finished,
            points: [Self.host: [0: 1, 1: 1], Self.guest: [0: 1, 1: 1], Self.third: [0: 1]]
        )

        let standings = room.standings(for: Self.guest)

        #expect(standings.map(\.place) == [1, 1, 3])
        #expect(standings.player?.id == Self.guest)
        #expect(standings.winners.map(\.id) == [Self.host, Self.guest])
        #expect(room.score(of: Self.third) == 1)
    }

    // MARK: - Giving Up
    @Test("A player who gave up holds nothing up: no round, no finish, no dropped phone")
    func gaveUpHoldsNothingUp() {
        var room = Self.room(stage: .playing, points: [Self.host: [0: 1], Self.guest: [0: 0]])
        room.match?.gaveUpPlayers = [Self.third]
        room.players[2].isConnected = false

        #expect(room.everyoneScored(round: 0))
        #expect(!room.isPaused)
        #expect(room.playingPlayers.map(\.id) == [Self.host, Self.guest])
        #expect(room.activePlayers.count == 3)

        room.match?.finishedPlayers = [Self.host, Self.guest]
        #expect(room.isMatchOver(isRace: false))
    }

    @Test("The match goes on while anyone still plays, and ends once nobody does")
    func matchGoesOnAfterGivingUp() {
        var room = Self.room(stage: .playing)
        room.match?.gaveUpPlayers = [Self.host, Self.guest]
        #expect(!room.isMatchOver(isRace: true))
        #expect(!room.isMatchOver(isRace: false))

        room.match?.gaveUpPlayers.insert(Self.third)
        #expect(room.isMatchOver(isRace: true))
        #expect(room.isMatchOver(isRace: false))
    }

    @Test("Whoever played to the end ranks above whoever gave up or left, whatever the score")
    func standingsAfterGivingUp() {
        var room = Self.room(
            stage: .playing,
            points: [Self.host: [0: 1, 1: 1, 2: 1], Self.guest: [0: 1], Self.third: [0: 1, 1: 1]]
        )
        room.match?.gaveUpPlayers = [Self.host]

        let live = room.standings(for: Self.host)
        #expect(live.map(\.id) == [Self.third, Self.guest, Self.host])
        #expect(live.map(\.place) == [1, 2, 3])
        #expect(live.map(\.isPlaying) == [true, true, false])
        #expect(live.player?.hasGivenUp == true)

        room.players[1].hasLeft = true
        room.stage = .finished
        let final = room.standings(for: Self.host)
        #expect(final.map(\.id) == [Self.third, Self.host, Self.guest])
        #expect(final.map(\.place) == [1, 2, 3])
        #expect(final.allSatisfy { !$0.isPlaying })
    }

    // MARK: - Messages
    @Test("A room reaches every phone whole: players, stage, and everyone's points")
    func roomRoundTrip() throws {
        let room = Self.room(stage: .playing, points: [Self.guest: [0: 1, 2: 0]])

        let decoded = try Self.roundTrip(room)

        #expect(decoded.roomID == room.roomID)
        #expect(decoded.hostID == room.hostID)
        #expect(decoded.players == room.players)
        #expect(decoded.stage == .playing)
        #expect(decoded.match?.points == room.match?.points)
        #expect(decoded.match?.gaveUpPlayers == room.match?.gaveUpPlayers)
    }

    @Test("Giving up survives the trip to the host")
    func givingUpRoundTrip() throws {
        let decoded = try PeerMessage.decode(from: PeerMessage.givingUp.encode())

        guard case .givingUp = decoded else {
            Issue.record("Expected giving up")
            return
        }
    }

    @Test("A player back after a drop sends every round they played meanwhile")
    func progressRoundTrip() throws {
        let rounds = [0: 1, 3: 2, 7: 1]

        let decoded = try PeerMessage.decode(from: PeerMessage.progress(rounds: rounds, finishedRounds: true).encode())

        guard case let .progress(received, finished) = decoded else {
            Issue.record("Expected progress")
            return
        }
        #expect(received == rounds)
        #expect(finished)
    }

    @Test("A keepalive survives the trip, so the other phone can tell it apart and drop it")
    func keepAliveRoundTrip() throws {
        let decoded = try PeerMessage.decode(from: PeerMessage.keepAlive.encode())

        guard case .keepAlive = decoded else {
            Issue.record("Expected a keepalive")
            return
        }
    }

    // MARK: - Listing
    @Test("A room nearby lists with its host, game, and how many are in")
    func listingRoundTrip() throws {
        let room = Self.room()

        let listing = try #require(
            RoomListing(hostPeer: MCPeerID(displayName: "Giga"), discoveryInfo: RoomListing.discoveryInfo(for: room))
        )

        #expect(listing.id == Self.roomID)
        #expect(listing.hostName == "Giga")
        #expect(listing.game == room.config.game)
        #expect(listing.playerCount == 3)
        #expect(listing.canJoin)
    }

    @Test("A room in a match, or full, lists but can't be joined")
    func listingClosed() throws {
        let peer = MCPeerID(displayName: "Giga")
        let inMatch = Self.room(stage: .playing)
        let full = Self.room(players: (0..<RoomSnapshot.capacity).map { Self.player(UUID(), "Player \($0)") })

        let playing = try #require(RoomListing(hostPeer: peer, discoveryInfo: RoomListing.discoveryInfo(for: inMatch)))
        let crowded = try #require(RoomListing(hostPeer: peer, discoveryInfo: RoomListing.discoveryInfo(for: full)))

        #expect(!playing.isOpen)
        #expect(!playing.canJoin)
        #expect(crowded.isFull)
        #expect(!crowded.canJoin)
    }

    @Test("A room from another version of the app doesn't list")
    func listingOtherVersion() {
        var info = RoomListing.discoveryInfo(for: Self.room())
        info["v"] = "1"

        #expect(RoomListing(hostPeer: MCPeerID(displayName: "Giga"), discoveryInfo: info) == nil)
        #expect(RoomListing(hostPeer: MCPeerID(displayName: "Giga"), discoveryInfo: nil) == nil)
    }
}

// MARK: - Fixtures
extension RoomTests {
    struct UnexpectedMessage: Error {}

    static func player(
        _ id: UUID,
        _ name: String,
        isReady: Bool = true,
        isConnected: Bool = true
    ) -> RoomPlayer {
        RoomPlayer(id: id, name: name, isReady: isReady, isConnected: isConnected, hasLeft: false)
    }

    /// The host, a guest, and a third player, everyone ready.
    static func players(guestConnected: Bool = true) -> [RoomPlayer] {
        [
            player(host, "Giga"),
            player(guest, "Ana", isConnected: guestConnected),
            player(third, "Nika"),
        ]
    }

    static func hello(_ playerID: UUID) -> RoomHello {
        RoomHello(roomID: roomID, playerID: playerID, name: "Guest")
    }

    /// A room with a match under way from the countdown on, or once `content` is given.
    static func room(
        config: PeerMessage.MatchConfig = LocalGameSetupTests.config(game: .quiz),
        stage: RoomStage? = nil,
        players: [RoomPlayer] = players(),
        content: MatchContent? = nil,
        points: [UUID: [Int: Int]] = [:]
    ) -> RoomSnapshot {
        let stage = stage ?? (content == nil ? .lobby : .playing)
        let match = stage == .lobby ? nil : MatchSnapshot(
            id: UUID(),
            content: content ?? .quiz([]),
            questionIndex: 0,
            points: points,
            finishedPlayers: [],
            gaveUpPlayers: []
        )
        return RoomSnapshot(
            roomID: roomID,
            hostID: host,
            players: players,
            config: config,
            stage: stage,
            match: match
        )
    }

    static func roundTrip(_ room: RoomSnapshot) throws -> RoomSnapshot {
        guard case let .room(decoded) = try PeerMessage.decode(from: PeerMessage.room(room).encode()) else {
            throw UnexpectedMessage()
        }
        return decoded
    }
}
