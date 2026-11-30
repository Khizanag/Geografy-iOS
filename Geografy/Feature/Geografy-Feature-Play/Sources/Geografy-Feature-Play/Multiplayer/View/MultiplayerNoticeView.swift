#if !os(tvOS)
import Geografy_Core_DesignSystem
import SwiftUI

/// A multiplayer screen that only says what is happening: a pulsing mark, a title, and a line under it, announced to
/// VoiceOver as it appears. A match that ended early and one waiting to reconnect both show it.
struct MultiplayerNoticeView: View {
    // MARK: - Properties
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let icon: String
    let title: String
    let message: LocalizedStringKey

    // MARK: - Body
    var body: some View {
        VStack(spacing: DesignSystem.Spacing.lg) {
            PulsingCirclesView(icon: icon, isAnimating: !reduceMotion, color: LocalMultiplayerEntryScreen.color)
                .accessibilityHidden(true)

            VStack(spacing: DesignSystem.Spacing.xs) {
                Text(title)
                    .font(DesignSystem.Font.title2)
                    .fontWeight(.bold)
                    .foregroundStyle(DesignSystem.Color.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(message)
                    .font(DesignSystem.Font.subheadline)
                    .foregroundStyle(DesignSystem.Color.textSecondary)
            }
            .multilineTextAlignment(.center)
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .screenBackground()
        .onAppear {
            AccessibilityNotification.Announcement(title).post()
        }
    }
}

// MARK: - Reconnecting
/// Covers a match while the link is down. The game waits underneath and carries on once the phones reconnect.
struct MatchReconnectingView: View {
    let opponentName: String

    var body: some View {
        MultiplayerNoticeView(
            icon: "antenna.radiowaves.left.and.right",
            title: String(localized: "Reconnecting to \(opponentName)", bundle: .module),
            message: """
                The game is paused and picks up where it stopped. Keep both phones close, with Wi-Fi or \
                Bluetooth on.
                """
        )
        .screenBackdrop()
    }
}
#endif
