#if !os(tvOS)
import Foundation

/// Why this phone's time in a room ended before a result, so the screen can say what happened.
public enum LocalMatchEnding: Equatable {
    /// The host gave up the match; or, on the host's phone, the last other player gave it up.
    case gaveUp(name: String)
    /// The host closed the room outside a match.
    case roomClosed(hostName: String)
    /// The room was out of reach for a minute; or, on the host's phone, the last other player was.
    case connectionLost(name: String)
    /// The host's questions didn't load on this phone.
    case questionsFailed
}
#endif
