import Foundation

/// A multiplayer match as a game's own screen sees it: how everyone else is doing, and where to report this player's
/// rounds. Every game plays a match through its normal screen with one of these; on its own, it has none.
@MainActor
protocol LocalMatch: AnyObject {
    /// Everyone else still playing, in the room's order.
    var rivals: [MatchRival] { get }
    /// Someone's phone dropped and the match waits for it; the game stops its clock and input.
    var isPaused: Bool { get }
    /// This player finished a round, worth `points`: a pin's score, 1 for a right answer, 1 for a word or a country.
    func didScore(round: Int, points: Int)
    /// This player has played every round; a race ends now, the other games once everyone has.
    func didFinishRounds()
}

/// Another player in a match, as a game shows them beside its own play.
struct MatchRival: Identifiable, Equatable {
    let id: UUID
    let name: String
    let score: Int
    let scoredRounds: Set<Int>
    let hasFinished: Bool
    /// Gave up: no longer playing, so nothing waits for them.
    let hasGivenUp: Bool

    /// Whether they've played this round, such as locking in a pin or answering a question.
    func hasScored(round: Int) -> Bool {
        scoredRounds.contains(round)
    }
}

// MARK: - Waiting
extension LocalMatch {
    /// Who a round still waits for: a rival's name, or how many, when several haven't played it yet.
    func waitingName(round: Int) -> String? {
        waitingName(for: rivals.filter { !$0.hasGivenUp && !$0.hasScored(round: round) })
    }

    /// Who the end of the match waits for, once this player has played every round.
    var finishWaitingName: String? {
        waitingName(for: rivals.filter { !$0.hasGivenUp && !$0.hasFinished })
    }

    private func waitingName(for waiting: [MatchRival]) -> String? {
        switch waiting.count {
        case 0: nil
        case 1: waiting[0].name
        default: String(localized: "\(waiting.count) players", bundle: .module)
        }
    }
}
