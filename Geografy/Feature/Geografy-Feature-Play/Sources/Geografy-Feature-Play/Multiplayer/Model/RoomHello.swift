#if !os(tvOS)
import Foundation

/// What a phone says when it knocks on a room, sent with the invitation, so the host knows who it is before letting
/// it in: someone new, or a player back after a drop.
struct RoomHello: Codable {
    /// Rooms and knocks from another version of the app never match, so phones that can't play together never try.
    static let currentVersion = 2

    let version: Int
    let roomID: UUID
    let playerID: UUID
    let name: String
}

// MARK: - Init
extension RoomHello {
    init(roomID: UUID, playerID: UUID, name: String) {
        self.init(version: Self.currentVersion, roomID: roomID, playerID: playerID, name: name)
    }
}
#endif
