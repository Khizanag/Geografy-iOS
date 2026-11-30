#if !os(tvOS)
import MultipeerConnectivity
import os

@MainActor
@Observable
public final class MultipeerSessionManager: NSObject, @unchecked Sendable {
    private(set) var connectedPeers: [MCPeerID] = []
    private(set) var discoveredPeers: [MCPeerID] = []
    private(set) var lastReceivedMessage: (peer: MCPeerID, message: PeerMessage)?
    /// iOS refused to advertise or browse, usually because Local Network access is off for the app.
    private(set) var isDiscoveryBlocked = false

    private let serviceType = "geografy-quiz"
    private let myPeerID: MCPeerID
    private var session: MCSession?
    private var advertiser: MCNearbyServiceAdvertiser?
    private var browser: MCNearbyServiceBrowser?
    /// The other player of a match that dropped: a host lets only them back in, a guest invites them once found.
    private var rejoiningPeer: MCPeerID?
    private var heartbeatTask: Task<Void, Never>?
    private var lastHeard = Date.now
    private let logger = Logger(subsystem: "com.khizanag.geografy", category: "multipeer")

    public var onMessageReceived: ((MCPeerID, PeerMessage) -> Void)?
    public var onPeerStateChanged: ((MCPeerID, MCSessionState) -> Void)?

    /// - Parameter displayName: The name nearby players see. iOS caps it at 63 bytes.
    init(displayName: String) {
        self.myPeerID = MCPeerID(displayName: Self.peerName(displayName))
        super.init()
    }

    /// Closes the connection when the screen that owns the match goes away mid-game, so the other phone hears it.
    isolated deinit {
        heartbeatTask?.cancel()
        advertiser?.stopAdvertisingPeer()
        browser?.stopBrowsingForPeers()
        session?.disconnect()
    }
}

// MARK: - Constants
private extension MultipeerSessionManager {
    static let heartbeatInterval = Duration.seconds(1)
    /// How long the other phone may stay silent before the link counts as dropped, though iOS hasn't said so yet.
    static let silenceLimit: TimeInterval = 8
}

// MARK: - Public API
extension MultipeerSessionManager {
    public func startAdvertising() {
        let newSession = MCSession(peer: myPeerID, securityIdentity: nil, encryptionPreference: .required)
        newSession.delegate = self
        session = newSession

        let newAdvertiser = MCNearbyServiceAdvertiser(peer: myPeerID, discoveryInfo: nil, serviceType: serviceType)
        newAdvertiser.delegate = self
        isDiscoveryBlocked = false
        newAdvertiser.startAdvertisingPeer()
        advertiser = newAdvertiser
    }

    public func stopAdvertising() {
        advertiser?.stopAdvertisingPeer()
        advertiser = nil
    }

    public func startBrowsing() {
        let newSession = MCSession(peer: myPeerID, securityIdentity: nil, encryptionPreference: .required)
        newSession.delegate = self
        session = newSession

        let newBrowser = MCNearbyServiceBrowser(peer: myPeerID, serviceType: serviceType)
        newBrowser.delegate = self
        isDiscoveryBlocked = false
        newBrowser.startBrowsingForPeers()
        browser = newBrowser
    }

    public func stopBrowsing() {
        browser?.stopBrowsingForPeers()
        browser = nil
    }

    /// Each invitation gets a fresh session, so a retry after a failed attempt starts clean.
    public func invitePeer(_ peerID: MCPeerID) {
        guard let browser else { return }
        let newSession = MCSession(peer: myPeerID, securityIdentity: nil, encryptionPreference: .required)
        newSession.delegate = self
        session = newSession
        browser.invitePeer(peerID, to: newSession, withContext: nil, timeout: 30)
    }

    /// Opens a new connection after a match dropped: a host advertises for the other player alone, a guest looks
    /// for the host and invites it as soon as it shows up.
    public func reopen(toRejoin peer: MCPeerID, asHost: Bool) {
        closeSession()
        rejoiningPeer = peer
        if asHost {
            startAdvertising()
        } else {
            startBrowsing()
        }
    }

    public func send(_ message: PeerMessage) {
        guard let session, !session.connectedPeers.isEmpty else { return }
        guard let data = try? message.encode() else { return }
        try? session.send(data, toPeers: session.connectedPeers, with: .reliable)
    }

    /// Tells the other player you're leaving, then closes the connection once the message has had time to go out.
    public func disconnect() {
        send(.disconnecting)
        heartbeatTask?.cancel()
        heartbeatTask = nil
        rejoiningPeer = nil
        let closing = session
        stopAdvertising()
        stopBrowsing()
        connectedPeers = []
        discoveredPeers = []
        session = nil
        Task {
            try? await Task.sleep(for: .milliseconds(500))
            closing?.disconnect()
        }
    }

    /// Closes the connection without a goodbye, for when the other player is already gone.
    public func closeSession() {
        heartbeatTask?.cancel()
        heartbeatTask = nil
        rejoiningPeer = nil
        session?.disconnect()
        stopAdvertising()
        stopBrowsing()
        connectedPeers = []
        discoveredPeers = []
        session = nil
    }
}

// MARK: - Helpers
private extension MultipeerSessionManager {
    static func peerName(_ name: String) -> String {
        var trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        while trimmed.utf8.count > 63 { trimmed.removeLast() }
        return trimmed.isEmpty ? "Player" : trimmed
    }

    func startHeartbeat() {
        lastHeard = .now
        guard heartbeatTask == nil else { return }
        heartbeatTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: Self.heartbeatInterval)
                guard !Task.isCancelled, let self else { return }
                beat()
            }
        }
    }

    /// Keeps the link busy, and reports the other phone gone once it has been silent too long.
    func beat() {
        guard let session, !session.connectedPeers.isEmpty else { return }
        guard Date.now.timeIntervalSince(lastHeard) < Self.silenceLimit else {
            logger.error("The other phone went silent; treating the link as dropped")
            lastHeard = .now
            session.connectedPeers.forEach { onPeerStateChanged?($0, .notConnected) }
            return
        }
        guard let data = try? PeerMessage.keepAlive.encode() else { return }
        try? session.send(data, toPeers: session.connectedPeers, with: .unreliable)
    }

    func isRejoining(_ peerID: MCPeerID) -> Bool {
        rejoiningPeer.map(peerID.isSamePlayer) ?? false
    }
}

// MARK: - Same Player
extension MCPeerID {
    /// A phone back after a drop may bring a new peer ID under the same name.
    func isSamePlayer(as other: MCPeerID) -> Bool {
        self == other || displayName == other.displayName
    }
}

// MARK: - MCSessionDelegate
extension MultipeerSessionManager: MCSessionDelegate {
    nonisolated public func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        nonisolated(unsafe) let peers = session.connectedPeers
        nonisolated(unsafe) let capturedPeer = peerID
        nonisolated(unsafe) let changedSession = session
        Task { @MainActor in
            // A connection already closed can still report late; only the current one speaks for the match.
            guard changedSession === self.session else { return }
            self.connectedPeers = peers
            if state == .connected {
                self.rejoiningPeer = nil
                self.startHeartbeat()
            }
            self.onPeerStateChanged?(capturedPeer, state)
        }
    }

    nonisolated public func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        guard let message = try? PeerMessage.decode(from: data) else { return }
        nonisolated(unsafe) let capturedPeer = peerID
        Task { @MainActor in
            self.lastHeard = .now
            if case .keepAlive = message { return }
            self.lastReceivedMessage = (capturedPeer, message)
            self.onMessageReceived?(capturedPeer, message)
        }
    }

    nonisolated public func session(
        _ session: MCSession,
        didReceive stream: InputStream,
        withName streamName: String,
        fromPeer peerID: MCPeerID
    ) {}

    nonisolated public func session(
        _ session: MCSession,
        didStartReceivingResourceWithName resourceName: String,
        fromPeer peerID: MCPeerID,
        with progress: Progress
    ) {}

    nonisolated public func session(
        _ session: MCSession,
        didFinishReceivingResourceWithName resourceName: String,
        fromPeer peerID: MCPeerID,
        at localURL: URL?,
        withError error: (any Error)?
    ) {}
}

// MARK: - MCNearbyServiceBrowserDelegate
extension MultipeerSessionManager: MCNearbyServiceBrowserDelegate {
    nonisolated public func browser(
        _ browser: MCNearbyServiceBrowser,
        foundPeer peerID: MCPeerID,
        withDiscoveryInfo info: [String: String]?
    ) {
        nonisolated(unsafe) let capturedPeer = peerID
        Task { @MainActor in
            if self.isRejoining(capturedPeer) {
                self.invitePeer(capturedPeer)
                return
            }
            if !self.discoveredPeers.contains(capturedPeer) {
                self.discoveredPeers.append(capturedPeer)
            }
        }
    }

    nonisolated public func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
        nonisolated(unsafe) let capturedPeer = peerID
        Task { @MainActor in
            self.discoveredPeers.removeAll { $0 == capturedPeer }
        }
    }

    nonisolated public func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: any Error) {
        let reason = error.localizedDescription
        Task { @MainActor in
            self.logger.error("Browsing didn't start: \(reason, privacy: .public)")
            self.isDiscoveryBlocked = true
        }
    }
}

// MARK: - MCNearbyServiceAdvertiserDelegate
extension MultipeerSessionManager: MCNearbyServiceAdvertiserDelegate {
    nonisolated public func advertiser(
        _ advertiser: MCNearbyServiceAdvertiser,
        didReceiveInvitationFromPeer peerID: MCPeerID,
        withContext context: Data?,
        invitationHandler: @escaping (Bool, MCSession?) -> Void
    ) {
        nonisolated(unsafe) let handler = invitationHandler
        nonisolated(unsafe) let capturedPeer = peerID
        Task { @MainActor in
            let hasOpponent = !(self.session?.connectedPeers.isEmpty ?? true)
            // After a drop, the seat is kept for the player who was in it.
            let isWelcome = self.rejoiningPeer == nil || self.isRejoining(capturedPeer)
            let accepts = !hasOpponent && isWelcome
            handler(accepts, accepts ? self.session : nil)
        }
    }

    nonisolated public func advertiser(
        _ advertiser: MCNearbyServiceAdvertiser,
        didNotStartAdvertisingPeer error: any Error
    ) {
        let reason = error.localizedDescription
        Task { @MainActor in
            self.logger.error("Advertising didn't start: \(reason, privacy: .public)")
            self.isDiscoveryBlocked = true
        }
    }
}
#endif
