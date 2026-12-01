#if !os(tvOS)
import Geografy_Core_DesignSystem
import SwiftUI

/// A multiplayer screen that only says what is happening: a pulsing mark, a title, and a line under it, announced to
/// VoiceOver as it appears. A room that ended early and one waiting for a phone to come back both show it.
struct MultiplayerNoticeView: View {
    // MARK: - Properties
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let icon: String
    let title: String
    let message: String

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
/// Covers the room while this phone's link to it is down. Everything waits underneath and carries on once it's back.
struct RoomReconnectingView: View {
    let roomTitle: String
    let onLeave: () -> Void

    var body: some View {
        MultiplayerNoticeView(
            icon: "antenna.radiowaves.left.and.right",
            title: String(localized: "Reconnecting to \(roomTitle)", bundle: .module),
            message: String(
                localized: """
                    Everything is paused and picks up where it stopped. Stay close, with Wi-Fi or Bluetooth on.
                    """,
                bundle: .module
            )
        )
        .bottomActionBar {
            GlassButton(
                "Leave Room",
                systemImage: "rectangle.portrait.and.arrow.right",
                role: .secondary,
                fullWidth: true,
                action: onLeave
            )
        }
        .screenBackdrop()
    }
}

// MARK: - Waiting for Players
/// Covers a match while other players' phones are out of reach. The host can play on without them.
struct MatchWaitingForPlayersView: View {
    let names: [String]
    /// The host's way to stop waiting; nil on a guest.
    let onContinue: (() -> Void)?

    var body: some View {
        MultiplayerNoticeView(icon: "wifi.exclamationmark", title: title, message: message)
            .bottomActionBar {
                if let onContinue {
                    GlassButton(continueTitle, systemImage: "forward.fill", fullWidth: true, action: onContinue)
                }
            }
            .screenBackdrop()
    }
}

private extension MatchWaitingForPlayersView {
    var title: String {
        names.count == 1
            ? String(localized: "Waiting for \(names[0])", bundle: .module)
            : String(localized: "Waiting for \(names.count) Players", bundle: .module)
    }

    var message: String {
        names.count == 1
            ? String(
                localized: "The match is paused until \(names[0])'s phone is back, for up to a minute.",
                bundle: .module
            )
            : String(localized: "The match is paused until their phones are back, for up to a minute.", bundle: .module)
    }

    var continueTitle: LocalizedStringKey {
        names.count == 1 ? "Continue Without \(names[0])" : "Continue Without Them"
    }
}
#endif
