#if !os(tvOS)
import Geografy_Core_Common
import Geografy_Core_DesignSystem
import Geografy_Core_Service
import SwiftUI

/// A match's result: this player's score and place, everyone's standings, and who got each round. A player who gave
/// up sees it while the others still play, the standings changing as they score, until the match ends. The room stays
/// open after, so the host can take everyone back to the lobby for another game.
public struct LocalMultiplayerResultScreen: View {
    // MARK: - Properties
    @Environment(XPService.self) private var xpService
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    @Bindable var coordinator: LocalMultiplayerCoordinator

    @State private var appeared = false
    @State private var xpAwarded = false
    @State private var isConfirmingClose = false

    // MARK: - Body
    public var body: some View {
        GameResultLayout(
            title: Text(resultTitle),
            message: Text(message),
            xpEarned: xpAwarded ? XPRules.multiplayer(won: outcome == .win) : 0,
            primaryAction: playAgainAction,
            onDone: done,
            hero: {
                IconBadge(resultIcon, color: resultColor, size: .hero)
                    .symbolEffect(.bounce, value: reduceMotion ? false : appeared)
                    .accessibilityHidden(true)
            },
            stats: { stats },
            details: { details }
        )
        .screenBackground()
        .onAppear {
            appeared = true
            announce()
            awardXPOnce()
        }
        .onChange(of: isLive) {
            announce()
            awardXPOnce()
        }
        .haptic(trigger: xpAwarded) { _, isAwarded in isAwarded && outcome == .win ? .success : nil }
        .alert("Close the Room?", isPresented: $isConfirmingClose) {
            Button("Close Room", role: .destructive) { coordinator.leave() }
            Button("Stay", role: .cancel) {}
        } message: {
            Text("The match ends for everyone still playing.")
        }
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
            icon: outcome == .win || outcome == .tie ? "crown.fill" : "list.number",
            color: DesignSystem.Color.orange
        )
    }

    /// Each round's answers wait for the end, so a player who gave up can't call them out to those still playing.
    var details: some View {
        VStack(spacing: DesignSystem.Spacing.lg) {
            MatchStandingsCard(standings: standings, scoreText: scoreText)
            if !isLive {
                MatchRoundSections(
                    rounds: coordinator.matchRounds,
                    game: coordinator.activeGame,
                    players: coordinator.room?.players ?? [],
                    playerID: coordinator.playerID
                )
            }
        }
    }
}

// MARK: - Actions
private extension LocalMultiplayerResultScreen {
    func announce() {
        let summary = String(
            localized: "\(resultTitle). You scored \(scoreText(coordinator.playerScore)), in \(placeText) place.",
            bundle: .module
        )
        AccessibilityNotification.Announcement(summary).post()
    }

    /// Once the match ends, for a player who played it to the end.
    func awardXPOnce() {
        guard !isLive, outcome != .gaveUp, !xpAwarded else { return }
        xpAwarded = true
        let isWin = outcome == .win
        xpService.award(XPRules.multiplayer(won: isWin), source: isWin ? .quizCompletedMedium : .quizCompletedEasy)
    }

    /// The host's phone is the room, so leaving it while others still play ends their match: it asks first.
    func done() {
        if coordinator.isHost, isLive {
            isConfirmingClose = true
        } else {
            coordinator.leave()
        }
    }
}

// MARK: - Outcome
private extension LocalMultiplayerResultScreen {
    enum Outcome {
        case win
        case tie
        case loss
        case gaveUp
    }

    var standings: [MatchStanding] {
        coordinator.standings
    }

    /// Others still play: the standings are live, and the result isn't final yet.
    var isLive: Bool {
        coordinator.room?.isInMatch == true
    }

    var outcome: Outcome {
        if coordinator.hasGivenUp { return .gaveUp }
        guard standings.player?.place == 1 else { return .loss }
        return standings.winners.count == 1 ? .win : .tie
    }

    var otherWinnerNames: String {
        names(of: standings.winners.filter { !$0.isPlayer })
    }

    func names(of standings: [MatchStanding]) -> String {
        standings.map(\.name).formatted(.list(type: .and).locale(locale))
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
        case .gaveUp where isLive || otherWinnerNames.isEmpty:
            String(localized: "You Gave Up", bundle: .module)
        case .gaveUp:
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
        case .gaveUp where isLive:
            liveSubtitle
        case .gaveUp:
            String(localized: "You gave up and came \(placeText) of \(standings.count).", bundle: .module)
        }
    }

    var liveSubtitle: String {
        let playing = standings.filter(\.isPlaying)
        guard !playing.isEmpty else { return String(localized: "Your score so far stands.", bundle: .module) }
        return String(localized: "Your score so far stands. Still playing: \(names(of: playing)).", bundle: .module)
    }

    /// A guest learns, once the match is over, that the next game is the host's to start.
    var message: String {
        guard !coordinator.isHost, !isLive else { return resultSubtitle }
        let hostName = coordinator.room?.host?.name ?? String(localized: "The host", bundle: .module)
        return String(localized: "\(resultSubtitle) \(hostName) can start another game.", bundle: .module)
    }

    var resultColor: Color {
        switch outcome {
        case .win: DesignSystem.Color.success
        case .tie, .gaveUp: DesignSystem.Color.warning
        case .loss: DesignSystem.Color.error
        }
    }

    var resultIcon: String {
        switch outcome {
        case .win: "trophy.fill"
        case .tie: "equal.circle.fill"
        case .loss: "flag.checkered"
        case .gaveUp: "flag.fill"
        }
    }

    /// The host takes the room back to its lobby, with everyone still in it, once the match is over.
    var playAgainAction: GameResultAction? {
        guard coordinator.isHost, !isLive else { return nil }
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
