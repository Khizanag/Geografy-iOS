import Geografy_Core_Common
#if !os(tvOS)
import Foundation

// MARK: - Room Changes
/// What decides the clocks: a change in any of these starts, pauses, or resumes them.
struct RoomMoment: Equatable {
    let stage: RoomStage
    let isPaused: Bool
    let questionIndex: Int?
    let matchID: UUID?
}

extension LocalMultiplayerCoordinator {
    /// Brings this phone's state and clocks in line with the room, after any change to it.
    func roomChanged() {
        syncState()
        guard let room else {
            cancelClocks()
            lastMoment = nil
            return
        }
        let moment = RoomMoment(
            stage: room.stage,
            isPaused: isPaused,
            questionIndex: room.match?.questionIndex,
            matchID: room.match?.id
        )
        let previous = lastMoment
        lastMoment = moment
        guard moment != previous else { return }
        if moment.isPaused {
            pauseClocks()
            return
        }
        let resumed = previous?.isPaused == true
        switch room.stage {
        case .countdown where previous?.stage != .countdown || resumed:
            runCountdown()
        case .playing:
            startQuestionTimer()
            if isHost { hostCheckProgress() }
        case .lobby, .finished:
            cancelClocks()
        default:
            break
        }
    }

    func syncState() {
        if ending != nil {
            state = .disconnected
            return
        }
        if hasGivenUp, room?.isInMatch == true {
            state = .finished
            return
        }
        switch room?.stage {
        case nil: state = .idle
        case .lobby: state = .lobby
        case .countdown:
            if case .countdown = state {} else { state = .countdown(remaining: 3) }
        case .playing: state = .playing
        case .finished: state = .finished
        }
    }

    /// Builds the match's questions once per match, and starts this player's own progress afresh for it. False when
    /// the questions don't load on this phone.
    func prepare(for snapshot: RoomSnapshot) -> Bool {
        let matchID = snapshot.match?.id
        guard matchID != builtMatchID else { return true }
        builtMatchID = matchID
        ownRounds = [:]
        hasFinishedRounds = false
        hasGivenUp = false
        hasSentReady = false
        questions = []
        guard case .quiz(let serialized) = snapshot.match?.content else { return true }
        let built = serialized.compactMap { $0.toQuizQuestion(using: countryDataService) }
        guard built.count == serialized.count else { return false }
        questions = built
        return true
    }

    /// Ends this phone's time in the room before a result, with a screen that says why.
    func end(_ reason: LocalMatchEnding) {
        if isHost {
            transport.send(.closing(gaveUp: true), to: connectedPeers)
        }
        transport.close()
        resetRoom()
        ending = reason
        syncState()
    }

    func resetRoom() {
        cancelClocks()
        seatTimers.values.forEach { $0.cancel() }
        seatTimers = [:]
        seats = [:]
        reconnectTask?.cancel()
        reconnectTask = nil
        retryTask?.cancel()
        retryTask = nil
        room = nil
        joiningRoom = nil
        isReconnecting = false
        ending = nil
        questions = []
        ownRounds = [:]
        hasFinishedRounds = false
        hasGivenUp = false
        hasSentReady = false
        builtMatchID = nil
        lastMoment = nil
        joinAttempts = 0
    }

    func setPoints(_ points: Int, player: UUID, round: Int) {
        room?.match?.points[player, default: [:]][round] = points
    }

    func updatePlayer(_ id: UUID, _ change: (inout RoomPlayer) -> Void) {
        guard var changed = room, let index = changed.players.firstIndex(where: { $0.id == id }) else { return }
        change(&changed.players[index])
        room = changed
    }
}

// MARK: - Clocks
extension LocalMultiplayerCoordinator {
    var questionIndex: Int {
        room?.match?.questionIndex ?? 0
    }

    /// Counts down 3, 2, 1 on every phone; the host's ends the countdown for everyone. A player who gave up during it
    /// stays on the result.
    func runCountdown() {
        countdownTask?.cancel()
        showCountdown(3)
        countdownTask = Task { [weak self] in
            for count in stride(from: 2, through: 0, by: -1) {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, let self else { return }
                showCountdown(count)
            }
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled, let self, isHost else { return }
            hostBeginPlaying()
        }
    }

    private func showCountdown(_ remaining: Int) {
        guard !hasGivenUp else { return }
        state = .countdown(remaining: remaining)
    }

    /// A timed quiz question counts as missed for a player who doesn't answer in time.
    func startQuestionTimer() {
        questionTimerTask?.cancel()
        guard room?.stage == .playing, activeGame == .quiz, activeDifficulty.hasTimer, !isPaused,
              !hasGivenUp else { return }
        let index = questionIndex
        guard ownRounds[index] == nil else { return }
        let duration = activeDifficulty.timerDuration
        questionTimerTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(duration))
            guard !Task.isCancelled else { return }
            self?.record(round: index, points: 0)
        }
    }

    func pauseClocks() {
        countdownTask?.cancel()
        countdownTask = nil
        questionTimerTask?.cancel()
        questionTimerTask = nil
        advanceTask?.cancel()
        advanceTask = nil
    }

    func cancelClocks() {
        pauseClocks()
        startTask?.cancel()
        startTask = nil
    }
}
#endif
