#if !os(tvOS)
import Geografy_Core_Common
import Geografy_Core_DesignSystem
import Geografy_Core_Service
import SwiftUI

/// A finished match: this player's score and place, everyone's standings, and who got each round. The room stays
/// open, so the host can take everyone back to the lobby for another game.
public struct LocalMultiplayerResultScreen: View {
    // MARK: - Properties
    @Environment(XPService.self) private var xpService
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    @Bindable var coordinator: LocalMultiplayerCoordinator

    @State private var appeared = false
    @State private var xpAwarded = false

    // MARK: - Body
    public var body: some View {
        GameResultLayout(
            title: Text(resultTitle),
            message: Text(message),
            xpEarned: xpAwarded ? XPRules.multiplayer(won: outcome == .win) : 0,
            primaryAction: playAgainAction,
            onDone: { coordinator.leave() },
            hero: {
                IconBadge(resultIcon, color: resultColor, size: .hero)
                    .symbolEffect(.bounce, value: reduceMotion ? false : appeared)
                    .accessibilityHidden(true)
            },
            stats: { stats },
            details: { details }
        )
        .screenBackground()
        .onAppear { awardXPOnce() }
        .haptic(trigger: xpAwarded) { _, isAwarded in isAwarded && outcome == .win ? .success : nil }
    }
}

// MARK: - Subviews
private extension LocalMultiplayerResultScreen {
    @ViewBuilder
    var stats: some View {
        StatTile(
            value: scoreText(coordinator.playerScore),
            label: "Your Score",
            icon: "star.fill",
            color: LocalMultiplayerEntryScreen.color
        )
        StatTile(
            value: placeText,
            label: "Place",
            icon: outcome == .loss ? "list.number" : "crown.fill",
            color: DesignSystem.Color.orange
        )
    }

    var details: some View {
        VStack(spacing: DesignSystem.Spacing.lg) {
            MatchStandingsCard(standings: standings, scoreText: scoreText)
            MatchRoundSections(
                rounds: coordinator.matchRounds,
                game: coordinator.activeGame,
                players: coordinator.room?.players ?? [],
                playerID: coordinator.playerID
            )
        }
    }
}

// MARK: - Actions
private extension LocalMultiplayerResultScreen {
    func awardXPOnce() {
        appeared = true
        guard !xpAwarded else { return }
        xpAwarded = true
        let summary = String(
            localized: "\(resultTitle). You scored \(scoreText(coordinator.playerScore)), in \(placeText) place.",
            bundle: .module
        )
        AccessibilityNotification.Announcement(summary).post()
        let isWin = outcome == .win
        xpService.award(XPRules.multiplayer(won: isWin), source: isWin ? .quizCompletedMedium : .quizCompletedEasy)
    }
}

// MARK: - Outcome
private extension LocalMultiplayerResultScreen {
    enum Outcome {
        case win
        case tie
        case loss
    }

    var standings: [MatchStanding] {
        coordinator.standings
    }

    var outcome: Outcome {
        guard standings.player?.place == 1 else { return .loss }
        return standings.winners.count == 1 ? .win : .tie
    }

    var otherWinnerNames: String {
        standings.winners.filter { !$0.isPlayer }.map(\.name).formatted(.list(type: .and).locale(locale))
    }

    var resultTitle: String {
        switch outcome {
        case .win:
            String(localized: "You Won", bundle: .module)
        case .tie where standings.count == 2:
            String(localized: "It's a Draw", bundle: .module)
        case .tie:
            String(localized: "You Tied for First", bundle: .module)
        case .loss:
            String(localized: "\(otherWinnerNames) Won", bundle: .module)
        }
    }

    var resultSubtitle: String {
        switch outcome {
        case .win:
            String(localized: "Nobody scored more than you.", bundle: .module)
        case .tie:
            String(localized: "You scored the same as \(otherWinnerNames).", bundle: .module)
        case .loss:
            String(localized: "You came \(placeText) of \(standings.count).", bundle: .module)
        }
    }

    /// A guest learns that the next game is the host's to start.
    var message: String {
        guard !coordinator.isHost else { return resultSubtitle }
        let hostName = coordinator.room?.host?.name ?? String(localized: "The host", bundle: .module)
        return String(localized: "\(resultSubtitle) \(hostName) can start another game.", bundle: .module)
    }

    var resultColor: Color {
        switch outcome {
        case .win: DesignSystem.Color.success
        case .tie: DesignSystem.Color.warning
        case .loss: DesignSystem.Color.error
        }
    }

    var resultIcon: String {
        switch outcome {
        case .win: "trophy.fill"
        case .tie: "equal.circle.fill"
        case .loss: "flag.checkered"
        }
    }

    /// The host takes the room back to its lobby, with everyone still in it.
    var playAgainAction: GameResultAction? {
        guard coordinator.isHost else { return nil }
        return GameResultAction("Play Again", systemImage: "arrow.2.squarepath") {
            coordinator.playAgain()
        }
    }

    var placeText: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .ordinal
        formatter.locale = locale
        let place = standings.player?.place ?? standings.count
        return formatter.string(from: place as NSNumber) ?? "\(place)"
    }

    /// Points in Pin Drop; elsewhere what was got right or found, out of all there was.
    func scoreText(_ score: Int) -> String {
        coordinator.activeGame == .pinDrop
            ? PinDropStyle.points(Double(score), locale: locale)
            : "\(score)/\(coordinator.roundCount)"
    }
}
#endif
