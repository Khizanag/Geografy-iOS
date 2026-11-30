#if !os(tvOS)
import Foundation

// MARK: - Reconnecting
/// A match whose link drops pauses instead of ending, while the phones find each other again.
extension LocalMultiplayerCoordinator {
    static let joinAttemptLimit = 3
    /// How long a dropped match waits for the other phone before it ends.
    static let reconnectWindow = Duration.seconds(60)

    var isPaused: Bool {
        isReconnecting
    }

    var isInMatch: Bool {
        switch state {
        case .countdown, .playing: true
        default: false
        }
    }

    /// Messages sent while the phones were apart never arrived, so each phone repeats where it is.
    func catchUpOpponent() {
        sessionManager.send(.resync(rounds: playerRoundPoints, finishedRounds: hasFinishedRounds))
        guard activeGame == .quiz else { return }
        if isHost {
            sessionManager.send(.advanceToNext(questionIndex: currentIndex))
        }
        if let answer = playerAnswers[currentIndex] {
            sessionManager.send(.answerSubmitted(
                questionIndex: currentIndex,
                optionID: answer.optionID,
                timeSpent: answer.timeSpent
            ))
        } else if questionTimerExpired {
            sessionManager.send(.timedOut(questionIndex: currentIndex))
        }
    }
}
#endif
