#if !os(tvOS)
import Foundation

// MARK: - Guest
/// A guest shows the room as the host last sent it, with its own rounds laid over it, and finds its way back to the
/// room on its own whenever the link drops.
extension LocalMultiplayerCoordinator {
    func knock(on roomID: UUID) {
        transport.connect(toRoom: roomID, hello: RoomHello(roomID: roomID, playerID: playerID, name: playerName))
    }

    func guestConnected() {
        retryTask?.cancel()
        retryTask = nil
        guard isReconnecting else { return }
        isReconnecting = false
        reconnectTask?.cancel()
        reconnectTask = nil
        // What went out while apart never arrived, so the host hears it all again; its copy of the room comes next.
        if room?.match != nil {
            transport.sendToHost(.progress(rounds: ownRounds, finishedRounds: hasFinishedRounds))
            if hasGivenUp {
                transport.sendToHost(.givingUp)
            }
        }
        roomChanged()
    }

    func guestReceive(_ message: PeerMessage) {
        switch message {
        case .room(let snapshot):
            guestApply(snapshot)
        case let .playerScored(player, round, points):
            guard player != playerID else { return }
            setPoints(points, player: player, round: round)
        case .closing(let gaveUp):
            let name = hostName
            end(gaveUp ? .gaveUp(name: name) : .roomClosed(hostName: name))
        case .ready, .scored, .finishedRounds, .progress, .givingUp, .leaving, .keepAlive:
            break
        }
    }

    func guestLinkLost() {
        guard room != nil else {
            // In, but dropped before the host sent the room: as good as a failed knock.
            guestAttemptFailed()
            return
        }
        beginReconnecting()
    }

    /// A knock that didn't get in. A guest finding its way back keeps trying until its minute is up; a guest joining
    /// tries a few times, then says so under the list.
    func guestAttemptFailed() {
        if isReconnecting, let roomID = room?.roomID {
            retry { $0.knock(on: roomID) }
            return
        }
        guard let joining = joiningRoom else { return }
        guard joinAttempts >= Self.joinAttemptLimit else {
            joinAttempts += 1
            retry { $0.knock(on: joining.id) }
            return
        }
        unreachableRoomName = joining.title
        joiningRoom = nil
        transport.browseRooms()
    }
}

// MARK: - Helpers
private extension LocalMultiplayerCoordinator {
    var hostName: String {
        room?.host?.name ?? joiningRoom?.hostName ?? String(localized: "The host", bundle: .module)
    }

    /// Takes the host's copy of the room, keeping this player's own rounds and I'm Ready, which the host may not
    /// have heard yet.
    func guestApply(_ snapshot: RoomSnapshot) {
        guard let player = snapshot.players.first(where: { $0.id == playerID }), !player.hasLeft else {
            // The room went on without this phone, after it was gone too long.
            end(.connectionLost(name: snapshot.host?.name ?? hostName))
            return
        }
        guard prepare(for: snapshot) else {
            end(.questionsFailed)
            return
        }
        var adopted = snapshot
        if var match = adopted.match {
            match.points[playerID, default: [:]].merge(ownRounds) { _, own in own }
            if hasFinishedRounds {
                match.finishedPlayers.insert(playerID)
            }
            if hasGivenUp {
                match.gaveUpPlayers.insert(playerID)
            }
            adopted.match = match
        }
        if hasSentReady, adopted.stage == .lobby, let index = adopted.players.firstIndex(where: { $0.id == playerID }) {
            adopted.players[index].isReady = true
        }
        joiningRoom = nil
        room = adopted
        roomChanged()
    }

    /// Pauses this phone and knocks on the room again, for a minute at most.
    func beginReconnecting() {
        guard let room else { return }
        if !isReconnecting {
            isReconnecting = true
            let name = hostName
            reconnectTask = Task { [weak self] in
                try? await Task.sleep(for: Self.reconnectWindow)
                guard !Task.isCancelled, let self else { return }
                end(.connectionLost(name: name))
            }
            roomChanged()
        }
        knock(on: room.roomID)
    }

    func retry(_ knock: @escaping (LocalMultiplayerCoordinator) -> Void) {
        retryTask?.cancel()
        retryTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled, let self else { return }
            knock(self)
        }
    }
}
#endif
