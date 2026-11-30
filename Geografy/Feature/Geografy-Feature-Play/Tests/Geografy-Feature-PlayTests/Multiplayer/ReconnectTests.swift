@testable import Geografy_Feature_Play
import MultipeerConnectivity
import Testing

@Suite("Multiplayer reconnect")
struct ReconnectTests {
    @Test("A catch-up after a drop carries every round the sender played")
    func resyncRoundTrip() throws {
        let rounds = [0: 1, 3: 2, 7: 1]
        let message = PeerMessage.resync(rounds: rounds, finishedRounds: true)

        let decoded = try PeerMessage.decode(from: message.encode())

        guard case let .resync(received, finished) = decoded else {
            Issue.record("Expected a resync")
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

    @Test("A phone back after a drop counts as the same player, by its peer ID or its name")
    func samePlayer() {
        let original = MCPeerID(displayName: "Mariam")
        let rejoined = MCPeerID(displayName: "Mariam")
        let stranger = MCPeerID(displayName: "Nika")

        #expect(original.isSamePlayer(as: original))
        #expect(rejoined.isSamePlayer(as: original))
        #expect(!stranger.isSamePlayer(as: original))
    }
}
