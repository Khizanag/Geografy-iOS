import Foundation

/// A player's place in a match, final once it ends.
struct MatchStanding: Identifiable, Equatable {
    let id: UUID
    let name: String
    let score: Int
    /// 1 for the best score. Players on the same score share a place, and the next place skips past them.
    let place: Int
    /// This phone's player.
    let isPlayer: Bool
    /// Left the room, or dropped for good, before the end.
    let hasLeft: Bool
    /// Gave up and watched the others finish. Ranked below everyone who played to the end.
    let hasGivenUp: Bool
    /// Still playing, while the match goes on.
    let isPlaying: Bool
}

// MARK: - Outcome
extension Array where Element == MatchStanding {
    /// This phone's player's line.
    var player: MatchStanding? {
        first(where: \.isPlayer)
    }

    /// Everyone in first place.
    var winners: [MatchStanding] {
        filter { $0.place == 1 }
    }
}
