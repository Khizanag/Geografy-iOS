import Geografy_Core_Common
#if !os(tvOS)
import Geografy_Core_DesignSystem
import SwiftUI

/// A room's lobby, the same for everyone in it: who's in, what the host picked, and the next step at the bottom. The
/// host picks the game and starts; a guest sees the host's choices and says it's ready.
public struct LocalMultiplayerLobbyScreen: View {
    // MARK: - Properties
    @Bindable var coordinator: LocalMultiplayerCoordinator

    // MARK: - Body
    public var body: some View {
        scrollContent
            .screenBackground()
            .navigationTitle(coordinator.room?.title ?? "")
            .navigationBarTitleDisplayMode(.inline)
            .bottomActionBar { bottomAction }
    }
}

// MARK: - Subviews
private extension LocalMultiplayerLobbyScreen {
    var scrollContent: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: DesignSystem.Spacing.xl) {
                if let notice = coordinator.lobbyNotice {
                    noticeCallout(notice)
                }
                if let room = coordinator.room {
                    RoomPlayersSection(room: room, playerID: coordinator.playerID)
                }
                if coordinator.isHost {
                    LocalMultiplayerHostSettings(coordinator: coordinator)
                } else if let config = coordinator.room?.config {
                    matchSettingsCard(config)
                }
            }
            .padding(.horizontal, DesignSystem.Spacing.md)
            .padding(.vertical, DesignSystem.Spacing.md)
            .readableContentWidth()
        }
    }
}

// MARK: - Notice
private extension LocalMultiplayerLobbyScreen {
    /// Why the last match ended early, while the room waits for players again.
    func noticeCallout(_ notice: LocalMatchEnding) -> some View {
        Callout(tint: DesignSystem.Color.warning) {
            Label {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
                    Text(notice.title)
                        .font(DesignSystem.Font.headline)
                        .foregroundStyle(DesignSystem.Color.textPrimary)
                    Text(notice.message)
                        .font(DesignSystem.Font.subheadline)
                        .foregroundStyle(DesignSystem.Color.textSecondary)
                }
            } icon: {
                Image(systemName: notice.icon)
                    .foregroundStyle(DesignSystem.Color.warning)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Match Settings
private extension LocalMultiplayerLobbyScreen {
    func settingsSummary(_ config: PeerMessage.MatchConfig) -> String {
        switch config.game {
        case .quiz:
            let region = config.region.displayName
            let difficulty = config.difficulty.displayName
            return String(
                localized: "\(region) · \(difficulty) · \(config.questionCount) questions",
                bundle: .module
            )
        case .mapPuzzle:
            let region = config.mapPuzzleContinent?.displayName ?? String(localized: "Whole World", bundle: .module)
            return String(localized: "\(region) · \(config.mapPuzzleQuestionCount.rawValue) rounds", bundle: .module)
        case .pinDrop:
            let pinDrop = config.pinDrop
            let map = pinDrop.showsBorders
                ? String(localized: "Borders", bundle: .module)
                : String(localized: "Coastlines only", bundle: .module)
            return String(
                localized: "\(pinDrop.region.displayName) · \(pinDrop.roundCount) rounds · \(map)",
                bundle: .module
            )
        case .speedRun:
            let map = config.speedRunShowsMap
                ? String(localized: "With map", bundle: .module)
                : String(localized: "No map", bundle: .module)
            return String(
                localized: "\(config.region.displayName) · \(map) · First to name them all wins",
                bundle: .module
            )
        case .wordSearch:
            let theme = config.wordSearchTheme.rawValue
            return String(localized: "\(theme) · First to find them all wins", bundle: .module)
        }
    }

    /// The host's choices, so a guest knows what's about to be played.
    func matchSettingsCard(_ config: PeerMessage.MatchConfig) -> some View {
        CardView {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                EyebrowLabel("Match Settings")
                Label(
                    config.game.title(quizType: config.quizType),
                    systemImage: config.game.systemImage(quizType: config.quizType)
                )
                    .font(DesignSystem.Font.headline)
                    .foregroundStyle(DesignSystem.Color.textPrimary)
                Text(settingsSummary(config))
                    .font(DesignSystem.Font.subheadline)
                    .foregroundStyle(DesignSystem.Color.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(DesignSystem.Spacing.md)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Bottom Action
private extension LocalMultiplayerLobbyScreen {
    /// The room's next step, in thumb reach: the host starts once everyone here is ready; a guest says it's ready,
    /// then waits for the host.
    @ViewBuilder
    var bottomAction: some View {
        if let room = coordinator.room {
            if coordinator.isHost {
                if room.canStart {
                    GlassButton("Start Match", systemImage: "play.fill", fullWidth: true) { coordinator.startMatch() }
                } else {
                    waitingButton(room.players.count < 2 ? "Waiting for Players" : "Waiting for Everyone to Be Ready")
                }
            } else if coordinator.hasSentReady {
                waitingButton("Waiting for \(room.host?.name ?? "the Host") to Start")
            } else {
                GlassButton("I'm Ready", systemImage: "hand.thumbsup.fill", fullWidth: true) { coordinator.markReady() }
            }
        }
    }

    func waitingButton(_ title: LocalizedStringKey) -> some View {
        GlassButton(title, systemImage: "hourglass", role: .secondary, fullWidth: true) {}
            .disabled(true)
    }
}
#endif
