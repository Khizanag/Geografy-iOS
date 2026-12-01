#if !os(tvOS)
import MultipeerConnectivity

// Multipeer calls these on its own queues; each one hops to the main actor and hands over to the transport.

// MARK: - MCSessionDelegate
extension MultipeerRoomTransport: MCSessionDelegate {
    nonisolated func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        nonisolated(unsafe) let changed = session
        nonisolated(unsafe) let peer = peerID
        Task { @MainActor in
            self.handleState(state, of: peer, in: changed)
        }
    }

    nonisolated func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        nonisolated(unsafe) let changed = session
        nonisolated(unsafe) let peer = peerID
        Task { @MainActor in
            self.handleData(data, from: peer, in: changed)
        }
    }

    nonisolated func session(
        _ session: MCSession,
        didReceive stream: InputStream,
        withName streamName: String,
        fromPeer peerID: MCPeerID
    ) {}

    nonisolated func session(
        _ session: MCSession,
        didStartReceivingResourceWithName resourceName: String,
        fromPeer peerID: MCPeerID,
        with progress: Progress
    ) {}

    nonisolated func session(
        _ session: MCSession,
        didFinishReceivingResourceWithName resourceName: String,
        fromPeer peerID: MCPeerID,
        at localURL: URL?,
        withError error: (any Error)?
    ) {}
}

// MARK: - MCNearbyServiceBrowserDelegate
extension MultipeerRoomTransport: MCNearbyServiceBrowserDelegate {
    nonisolated func browser(
        _ browser: MCNearbyServiceBrowser,
        foundPeer peerID: MCPeerID,
        withDiscoveryInfo info: [String: String]?
    ) {
        nonisolated(unsafe) let finder = browser
        nonisolated(unsafe) let peer = peerID
        Task { @MainActor in
            self.handleFound(peer, info: info, by: finder)
        }
    }

    nonisolated func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
        nonisolated(unsafe) let finder = browser
        nonisolated(unsafe) let peer = peerID
        Task { @MainActor in
            self.handleLost(peer, by: finder)
        }
    }

    nonisolated func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: any Error) {
        let reason = error.localizedDescription
        Task { @MainActor in
            self.handleDiscoveryFailure(reason)
        }
    }
}

// MARK: - MCNearbyServiceAdvertiserDelegate
extension MultipeerRoomTransport: MCNearbyServiceAdvertiserDelegate {
    nonisolated func advertiser(
        _ advertiser: MCNearbyServiceAdvertiser,
        didReceiveInvitationFromPeer peerID: MCPeerID,
        withContext context: Data?,
        invitationHandler: @escaping (Bool, MCSession?) -> Void
    ) {
        nonisolated(unsafe) let reply = invitationHandler
        nonisolated(unsafe) let peer = peerID
        Task { @MainActor in
            self.handleInvitation(from: peer, context: context, reply: reply)
        }
    }

    nonisolated func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didNotStartAdvertisingPeer error: any Error) {
        let reason = error.localizedDescription
        Task { @MainActor in
            self.handleDiscoveryFailure(reason)
        }
    }
}
#endif
