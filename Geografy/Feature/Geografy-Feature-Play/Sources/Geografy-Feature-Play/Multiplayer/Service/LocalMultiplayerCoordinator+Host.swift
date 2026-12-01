import Geografy_Core_Common
#if !os(tvOS)
import Geografy_Core_Service
import MultipeerConnectivity

// MARK: - Host Actions
/// The host keeps the room: who sits where, the settings, and the match. Every change goes out to everyone as the
/// whole room, so a guest never has to piece it together.
extension LocalMultiplayerCoordinator {
    public func startMatch() {
        guard isHost, room?.stage == .lobby, room?.canStart == true else { return }
        switch game {
        case .quiz:
            let generated = QuestionGenerator.generate(
                type: quizType,
                countries: region.filter(countryDataService.countries),
                count: questionCount.rawValue,
                optionCount: max(difficulty.optionCount, 4),
                comparisonMetric: comparisonMetric
            )
            guard !generated.isEmpty else { return }
            begin(.quiz(generated.map(SerializableQuestion.init(from:))))
        case .mapPuzzle:
            startWhenReady { await $0.makeMapPuzzleSetup() }
        case .pinDrop:
            startWhenReady { await $0.makePinDropSetup() }
        case .speedRun:
            begin(.game(.speedRun))
        case .wordSearch:
            begin(.game(.wordSearch(WordSearchService().makePuzzle(theme: wordSearchTheme))))
        }
    }

    /// Takes the room back to its lobby after a result, with everyone still in it, to pick and start another game.
    public func playAgain() {
        guard isHost, room?.stage == .finished else { return }
        reopenLobby()
    }

    /// The room back in its lobby, keeping everyone still here and dropping who left, all of them to get ready anew.
    private func reopenLobby() {
        guard var changed = room else { return }
        releaseSeats { $0.hasLeft || !$0.isConnected }
        changed.players.removeAll { $0.hasLeft || !$0.isConnected }
        for index in changed.players.indices where changed.players[index].id != playerID {
            changed.players[index].isReady = false
        }
        changed.match = nil
        changed.stage = .lobby
        changed.config = currentConfig
        room = changed
        _ = prepare(for: changed)
        publish()
    }

    /// Stops waiting for the players whose phones dropped, and plays on without them.
    public func continueWithoutMissingPlayers() {
        guard isHost, let room, room.isPaused else { return }
        for player in room.reconnectingPlayers {
            removePlayer(player.id)
        }
    }
}

// MARK: - Seats
extension LocalMultiplayerCoordinator {
    /// Every guest's phone the room reaches now.
    var connectedPeers: [MCPeerID] {
        Array(seats.keys)
    }

    /// Sends the whole room to everyone in it, refreshes what phones nearby see, and moves this phone along.
    func publish() {
        guard isHost, let room else { return }
        transport.send(.room(room), to: connectedPeers)
        transport.updateListing(RoomListing.discoveryInfo(for: room))
        roomChanged()
    }

    func hostSeat(_ peer: MCPeerID, hello: RoomHello?) {
        guard let hello, var changed = room, changed.admits(hello) else { return }
        // A player back after a drop may still have its old link here; only the newest one counts.
        seats = seats.filter { $0.value != hello.playerID }
        seats[peer] = hello.playerID
        seatTimers.removeValue(forKey: hello.playerID)?.cancel()
        if let index = changed.players.firstIndex(where: { $0.id == hello.playerID }) {
            changed.players[index].isConnected = true
            changed.players[index].name = hello.name
        } else {
            changed.players.append(
                RoomPlayer(id: hello.playerID, name: hello.name, isReady: false, isConnected: true, hasLeft: false)
            )
        }
        room = changed
        publish()
    }

    /// A guest's phone dropped: the room keeps its seat for a minute, and a match waits for it meanwhile.
    func hostUnseat(_ peer: MCPeerID) {
        guard let playerID = seats.removeValue(forKey: peer) else { return }
        updatePlayer(playerID) { $0.isConnected = false }
        seatTimers[playerID]?.cancel()
        seatTimers[playerID] = Task { [weak self] in
            try? await Task.sleep(for: Self.reconnectWindow)
            guard !Task.isCancelled, let self else { return }
            seatTimers[playerID] = nil
            removePlayer(playerID)
        }
        publish()
    }

    func hostReceive(_ message: PeerMessage, from peer: MCPeerID) {
        guard let player = seats[peer] else { return }
        switch message {
        case .ready:
            guard room?.stage == .lobby else { return }
            updatePlayer(player) { $0.isReady = true }
            publish()
        case let .scored(round, points):
            hostApplyScore(player: player, round: round, points: points)
        case .finishedRounds:
            hostMarkFinished(player)
        case let .progress(rounds, finishedRounds):
            for (round, points) in rounds {
                hostApplyScore(player: player, round: round, points: points)
            }
            if finishedRounds {
                hostMarkFinished(player)
            }
        case .givingUp:
            hostGiveUp(player)
        case .leaving:
            removePlayer(player)
        case .room, .playerScored, .closing, .keepAlive:
            break
        }
    }

    /// Takes a player out of the room. In a match they stay on its result as having left, and the match goes on for
    /// everyone still playing.
    func removePlayer(_ id: UUID) {
        guard isHost, id != playerID, var changed = room,
              let index = changed.players.firstIndex(where: { $0.id == id }) else { return }
        releaseSeats { $0.id == id }
        if changed.stage == .lobby {
            changed.players.remove(at: index)
        } else {
            changed.players[index].hasLeft = true
            changed.players[index].isConnected = false
        }
        room = changed
        if !hostCheckProgress() {
            publish()
        }
    }

    private func releaseSeats(where isReleased: (RoomPlayer) -> Bool) {
        guard let room else { return }
        for player in room.players where isReleased(player) {
            seatTimers.removeValue(forKey: player.id)?.cancel()
            seats = seats.filter { $0.value != player.id }
        }
    }
}

// MARK: - Match
extension LocalMultiplayerCoordinator {
    /// Starts the countdown on every phone with what the host picked. Whoever dropped in the lobby sits it out.
    func begin(_ content: MatchContent) {
        guard var changed = room, changed.stage == .lobby else { return }
        releaseSeats { !$0.isConnected }
        changed.players.removeAll { !$0.isConnected }
        changed.config = currentConfig
        changed.match = MatchSnapshot(
            id: UUID(),
            content: content,
            questionIndex: 0,
            points: [:],
            finishedPlayers: [],
            gaveUpPlayers: []
        )
        changed.stage = .countdown
        guard prepare(for: changed) else { return }
        room = changed
        publish()
    }

    func hostBeginPlaying() {
        guard room?.stage == .countdown, !isPaused else { return }
        room?.stage = .playing
        publish()
    }

    /// Counts a round once, passes it on to everyone, and sees whether the match can move on.
    func hostApplyScore(player: UUID, round: Int, points: Int) {
        guard let room, room.match != nil, room.stage == .playing || room.stage == .finished,
              !room.hasScored(player, round: round) else { return }
        setPoints(points, player: player, round: round)
        transport.send(.playerScored(player: player, round: round, points: points), to: connectedPeers)
        hostCheckProgress()
    }

    func hostMarkFinished(_ player: UUID) {
        guard room?.stage == .playing, room?.hasFinished(player) == false else { return }
        room?.match?.finishedPlayers.insert(player)
        if !hostCheckProgress() {
            publish()
        }
    }

    /// A player stops playing but stays in the room, to watch the others finish.
    func hostGiveUp(_ player: UUID) {
        guard room?.isInMatch == true, room?.hasGivenUp(player) == false else { return }
        room?.match?.gaveUpPlayers.insert(player)
        if !hostCheckProgress() {
            publish()
        }
    }

    /// Moves the match on when it can: a quiz to its next question once everyone playing has answered, any game to
    /// its result once it's over or nobody is left playing. True when the match just ended.
    @discardableResult
    func hostCheckProgress() -> Bool {
        guard isHost, let room, room.stage == .playing, !isPaused, let match = room.match else { return false }
        if activeGame == .quiz, !room.playingPlayers.isEmpty {
            if room.everyoneScored(round: match.questionIndex) {
                scheduleAdvance()
            }
            return false
        }
        guard room.isMatchOver(isRace: activeGame.isRace) else { return false }
        finishMatch()
        return true
    }

    func finishMatch() {
        room?.stage = .finished
        publish()
    }

    /// Sends the host's new settings to the lobby.
    func shareSettings() {
        guard isHost, room?.stage == .lobby else { return }
        room?.config = currentConfig
        publish()
    }
}

// MARK: - Helpers
private extension LocalMultiplayerCoordinator {
    /// Gives everyone a moment to see the answer before the next question.
    func scheduleAdvance() {
        guard advanceTask == nil else { return }
        advanceTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled, let self else { return }
            advanceTask = nil
            advanceQuiz()
        }
    }

    func advanceQuiz() {
        guard let room, room.stage == .playing, !isPaused, let match = room.match,
              room.everyoneScored(round: match.questionIndex) else { return }
        guard match.questionIndex + 1 < questions.count else {
            finishMatch()
            return
        }
        self.room?.match?.questionIndex += 1
        publish()
    }

    /// Starts once a setup that needs the map's shapes is ready, if the lobby is still waiting for it.
    func startWhenReady(_ makeSetup: @escaping (LocalMultiplayerCoordinator) async -> LocalGameSetup?) {
        startTask?.cancel()
        startTask = Task { [weak self] in
            guard let self, let setup = await makeSetup(self), !Task.isCancelled, room?.stage == .lobby else { return }
            begin(.game(setup))
        }
    }
}
#endif
