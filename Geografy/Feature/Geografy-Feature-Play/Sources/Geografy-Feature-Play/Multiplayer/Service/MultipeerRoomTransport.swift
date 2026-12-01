#if !os(tvOS)
import MultipeerConnectivity
import os

/// The Multipeer link under a room. A host advertises its room and keeps one session for everyone in it. A guest
/// lists the rooms nearby, and reaches one through a fresh connection on every attempt, so a failed try never leaves
/// a half-open link behind for the host to mistake for the player. Every connected phone hears from the other side at
/// least once a second; one silent for too long counts as gone.
@MainActor
@Observable
final class MultipeerRoomTransport: NSObject, @unchecked Sendable {
    enum Event {
        /// A phone is in: on the host, a guest with what it said when it knocked; on a guest, the host.
        case connected(MCPeerID, RoomHello?)
        case disconnected(MCPeerID)
        case received(PeerMessage, from: MCPeerID)
        /// A guest's attempt to reach its room failed: the room wasn't found in time, or didn't let it in.
        case attemptFailed
    }

    /// Rooms nearby, for a guest picking one.
    private(set) var rooms: [RoomListing] = []
    /// iOS refused to advertise or browse, usually because Local Network access is off for the app.
    private(set) var isDiscoveryBlocked = false

    /// The name other phones see. iOS caps it at 63 bytes.
    @ObservationIgnored var displayName: String
    @ObservationIgnored var onEvent: ((Event) -> Void)?
    /// On a host, whether to let a knocking phone into the room.
    @ObservationIgnored var admits: ((RoomHello) -> Bool)?

    @ObservationIgnored private var session: MCSession?
    @ObservationIgnored private var isHosting = false
    @ObservationIgnored private var hostIdentity: MCPeerID?
    @ObservationIgnored private var advertiser: MCNearbyServiceAdvertiser?
    @ObservationIgnored private var advertisedInfo: [String: String] = [:]
    @ObservationIgnored private var listingTask: Task<Void, Never>?
    /// Phones the host let in, with what they said, until their connection completes.
    @ObservationIgnored private var knocks: [MCPeerID: RoomHello] = [:]
    @ObservationIgnored private var roomBrowser: MCNearbyServiceBrowser?
    @ObservationIgnored private var browsingTask: Task<Void, Never>?
    /// Rooms the current room browser has found, so the next renewal drops the ones it didn't.
    @ObservationIgnored private var seenRoomIDs: Set<UUID> = []
    @ObservationIgnored private var lostRooms: [MCPeerID: Task<Void, Never>] = [:]
    @ObservationIgnored private var attempt: Attempt?
    /// On a guest, the host it reached or is reaching.
    @ObservationIgnored private var hostPeer: MCPeerID?
    @ObservationIgnored private var heartbeatTask: Task<Void, Never>?
    /// When each connected phone was last heard. A phone counted as gone leaves it, and stays gone.
    @ObservationIgnored private var lastHeard: [MCPeerID: Date] = [:]
    @ObservationIgnored private let logger = Logger(subsystem: "com.khizanag.geografy", category: "multipeer")

    init(displayName: String) {
        self.displayName = displayName
        super.init()
    }

    isolated deinit {
        heartbeatTask?.cancel()
        listingTask?.cancel()
        browsingTask?.cancel()
        attempt?.timeout?.cancel()
        attempt?.browser.stopBrowsingForPeers()
        advertiser?.stopAdvertisingPeer()
        roomBrowser?.stopBrowsingForPeers()
        session?.disconnect()
    }
}

// MARK: - Constants
extension MultipeerRoomTransport {
    static let serviceType = "geografy-quiz"
    static let heartbeatInterval = Duration.seconds(1)
    /// How long a phone may stay silent before its link counts as dropped, though iOS hasn't said so yet.
    static let silenceLimit: TimeInterval = 8
    static let attemptLimit = Duration.seconds(15)
    static let invitationTimeout: TimeInterval = 10
    /// How often the room list starts over with a fresh browser. iOS reports a room once, with what it said then,
    /// and not again when its host re-advertises a change, so only a new browser sees a room's current details.
    static let roomBrowserRenewal = Duration.seconds(5)
}

/// One try at reaching a room: its own identity, browser, and session, all thrown away if it fails.
private struct Attempt {
    let roomID: UUID
    let hello: Data
    let browser: MCNearbyServiceBrowser
    var timeout: Task<Void, Never>?
}

// MARK: - Host
extension MultipeerRoomTransport {
    func openRoom(advertising info: [String: String]) {
        tearDown()
        let identity = makeIdentity()
        hostIdentity = identity
        session = makeSession(for: identity)
        isHosting = true
        advertise(info)
    }

    /// Advertises the room's new details, a moment later so a burst of changes restarts the advertiser once.
    func updateListing(_ info: [String: String]) {
        guard isHosting, info != advertisedInfo else { return }
        listingTask?.cancel()
        listingTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled, let self, isHosting else { return }
            advertise(info)
        }
    }

    func send(_ message: PeerMessage, to peers: [MCPeerID]) {
        guard let session, let data = try? message.encode() else { return }
        let targets = peers.filter { session.connectedPeers.contains($0) }
        guard !targets.isEmpty else { return }
        do {
            try session.send(data, toPeers: targets, with: .reliable)
        } catch {
            logger.error("Sending failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}

// MARK: - Guest
extension MultipeerRoomTransport {
    /// Lists the rooms nearby until stopped, renewing the browser now and then so each room's details stay current.
    func browseRooms() {
        guard browsingTask == nil else { return }
        isDiscoveryBlocked = false
        browsingTask = Task { [weak self] in
            while !Task.isCancelled {
                self?.renewRoomBrowser()
                try? await Task.sleep(for: Self.roomBrowserRenewal)
            }
        }
    }

    func stopBrowsingRooms() {
        browsingTask?.cancel()
        browsingTask = nil
        roomBrowser?.stopBrowsingForPeers()
        roomBrowser = nil
        seenRoomIDs = []
        lostRooms.values.forEach { $0.cancel() }
        lostRooms = [:]
        rooms = []
    }

    /// Starts one attempt at reaching a room, closing any link or attempt before it. Reports `.connected` once in,
    /// or `.attemptFailed`.
    func connect(toRoom roomID: UUID, hello: RoomHello) {
        tearDown()
        guard let helloData = try? JSONEncoder().encode(hello) else { return }
        let identity = makeIdentity()
        session = makeSession(for: identity)
        let browser = MCNearbyServiceBrowser(peer: identity, serviceType: Self.serviceType)
        browser.delegate = self
        var newAttempt = Attempt(roomID: roomID, hello: helloData, browser: browser)
        newAttempt.timeout = Task { [weak self] in
            try? await Task.sleep(for: Self.attemptLimit)
            guard !Task.isCancelled else { return }
            self?.failAttempt()
        }
        attempt = newAttempt
        isDiscoveryBlocked = false
        browser.startBrowsingForPeers()
    }

    func sendToHost(_ message: PeerMessage) {
        guard let hostPeer else { return }
        send(message, to: [hostPeer])
    }
}

// MARK: - Both
extension MultipeerRoomTransport {
    /// Closes everything this phone has open. A message sent just before still goes out: the connection closes a
    /// moment later.
    func close() {
        let closing = session
        session = nil
        tearDown()
        Task {
            try? await Task.sleep(for: .milliseconds(500))
            closing?.disconnect()
        }
    }

    /// Back from the background, where iOS stops advertising and browsing: starts them again.
    func resume() {
        if isHosting {
            let info = advertisedInfo
            advertisedInfo = [:]
            advertise(info)
        }
        if browsingTask != nil {
            stopBrowsingRooms()
            browseRooms()
        }
    }
}

// MARK: - Events
extension MultipeerRoomTransport {
    func handleState(_ state: MCSessionState, of peer: MCPeerID, in changed: MCSession) {
        guard changed === session else { return }
        switch state {
        case .connected where isHosting:
            lastHeard[peer] = .now
            startHeartbeat()
            onEvent?(.connected(peer, knocks.removeValue(forKey: peer)))
        case .connected:
            guard peer == hostPeer else { return }
            attempt?.timeout?.cancel()
            attempt?.browser.stopBrowsingForPeers()
            attempt = nil
            lastHeard[peer] = .now
            startHeartbeat()
            onEvent?(.connected(peer, nil))
        case .notConnected where isHosting:
            knocks[peer] = nil
            guard lastHeard.removeValue(forKey: peer) != nil else { return }
            onEvent?(.disconnected(peer))
        case .notConnected:
            guard peer == hostPeer else { return }
            if attempt != nil {
                failAttempt()
            } else {
                linkLost()
            }
        default:
            break
        }
    }

    func handleData(_ data: Data, from peer: MCPeerID, in changed: MCSession) {
        guard changed === session, lastHeard[peer] != nil else { return }
        guard isHosting || peer == hostPeer else { return }
        lastHeard[peer] = .now
        guard let message = try? PeerMessage.decode(from: data) else { return }
        if case .keepAlive = message { return }
        onEvent?(.received(message, from: peer))
    }

    func handleInvitation(from peer: MCPeerID, context: Data?, reply: (Bool, MCSession?) -> Void) {
        guard isHosting, let session,
              let hello = context.flatMap({ try? JSONDecoder().decode(RoomHello.self, from: $0) }),
              admits?(hello) == true else {
            reply(false, nil)
            return
        }
        knocks[peer] = hello
        reply(true, session)
    }

    func handleFound(_ peer: MCPeerID, info: [String: String]?, by browser: MCNearbyServiceBrowser) {
        guard let listing = RoomListing(hostPeer: peer, discoveryInfo: info) else { return }
        if let attempt, browser === attempt.browser {
            guard listing.id == attempt.roomID, hostPeer == nil, let session else { return }
            hostPeer = peer
            browser.invitePeer(peer, to: session, withContext: attempt.hello, timeout: Self.invitationTimeout)
        } else if browser === roomBrowser {
            seenRoomIDs.insert(listing.id)
            lostRooms.removeValue(forKey: peer)?.cancel()
            rooms.removeAll { $0.hostPeer == peer || $0.id == listing.id }
            rooms.append(listing)
            rooms.sort { $0.hostName.localizedStandardCompare($1.hostName) == .orderedAscending }
        }
    }

    /// A host re-advertising a changed room is lost and found again, so a room leaves the list only once it's
    /// still gone a moment later.
    func handleLost(_ peer: MCPeerID, by browser: MCNearbyServiceBrowser) {
        guard browser === roomBrowser else { return }
        lostRooms[peer]?.cancel()
        lostRooms[peer] = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled, let self else { return }
            rooms.removeAll { $0.hostPeer == peer }
            lostRooms[peer] = nil
        }
    }

    func handleDiscoveryFailure(_ reason: String) {
        logger.error("Discovery didn't start: \(reason, privacy: .public)")
        isDiscoveryBlocked = true
    }
}

// MARK: - Helpers
private extension MultipeerRoomTransport {
    func makeIdentity() -> MCPeerID {
        var name = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        while name.utf8.count > 63 { name.removeLast() }
        return MCPeerID(displayName: name.isEmpty ? "Player" : name)
    }

    func makeSession(for identity: MCPeerID) -> MCSession {
        let newSession = MCSession(peer: identity, securityIdentity: nil, encryptionPreference: .required)
        newSession.delegate = self
        return newSession
    }

    /// A fresh browser in place of the last one, first dropping the rooms the last one never found.
    func renewRoomBrowser() {
        if roomBrowser != nil {
            rooms.removeAll { !seenRoomIDs.contains($0.id) }
        }
        roomBrowser?.stopBrowsingForPeers()
        seenRoomIDs = []
        let browser = MCNearbyServiceBrowser(peer: makeIdentity(), serviceType: Self.serviceType)
        browser.delegate = self
        browser.startBrowsingForPeers()
        roomBrowser = browser
    }

    func advertise(_ info: [String: String]) {
        guard let hostIdentity, info != advertisedInfo || advertiser == nil else { return }
        advertiser?.stopAdvertisingPeer()
        let newAdvertiser = MCNearbyServiceAdvertiser(
            peer: hostIdentity,
            discoveryInfo: info,
            serviceType: Self.serviceType
        )
        newAdvertiser.delegate = self
        isDiscoveryBlocked = false
        newAdvertiser.startAdvertisingPeer()
        advertiser = newAdvertiser
        advertisedInfo = info
    }

    /// Everything but the room list: the room, the link, the attempt, and the heartbeat.
    func tearDown() {
        heartbeatTask?.cancel()
        heartbeatTask = nil
        listingTask?.cancel()
        listingTask = nil
        attempt?.timeout?.cancel()
        attempt?.browser.stopBrowsingForPeers()
        attempt = nil
        advertiser?.stopAdvertisingPeer()
        advertiser = nil
        advertisedInfo = [:]
        session?.disconnect()
        session = nil
        isHosting = false
        hostIdentity = nil
        hostPeer = nil
        knocks = [:]
        lastHeard = [:]
    }

    func failAttempt() {
        guard attempt != nil else { return }
        tearDown()
        onEvent?(.attemptFailed)
    }

    func linkLost() {
        guard let host = hostPeer else { return }
        tearDown()
        onEvent?(.disconnected(host))
    }

    func startHeartbeat() {
        guard heartbeatTask == nil else { return }
        heartbeatTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: Self.heartbeatInterval)
                guard !Task.isCancelled, let self else { return }
                beat()
            }
        }
    }

    /// Keeps every link busy, and reports a phone gone once it has been silent too long.
    func beat() {
        let now = Date.now
        let silent = lastHeard.filter { now.timeIntervalSince($0.value) >= Self.silenceLimit }.map(\.key)
        for peer in silent {
            logger.error("A phone went silent; treating its link as dropped")
            lastHeard[peer] = nil
            if isHosting {
                onEvent?(.disconnected(peer))
            } else {
                linkLost()
                return
            }
        }
        guard let session, let data = try? PeerMessage.keepAlive.encode() else { return }
        let alive = lastHeard.keys.filter { session.connectedPeers.contains($0) }
        guard !alive.isEmpty else { return }
        try? session.send(data, toPeers: Array(alive), with: .unreliable)
    }
}
#endif
