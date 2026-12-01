#if !os(tvOS)
import Foundation

/// Where this phone is in Multiplayer: outside any room, in a room's lobby or match, or out of one that ended early.
public enum LocalMatchState: Equatable {
    case idle
    case lobby
    case countdown(remaining: Int)
    case playing
    case finished
    case disconnected
}
#endif
