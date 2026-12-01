#if !os(tvOS)
import Geografy_Core_DesignSystem
import SwiftUI

/// What happened when a room ends early: the host gave up or closed it, the last other player left, or the link
/// stayed down. Done goes back to the rooms nearby.
struct LocalMultiplayerEndingView: View {
    // MARK: - Properties
    let coordinator: LocalMultiplayerCoordinator

    // MARK: - Body
    var body: some View {
        MultiplayerNoticeView(icon: icon, title: title, message: message)
            .navigationTitle("Multiplayer")
            .navigationBarTitleDisplayMode(.inline)
            .bottomActionBar {
                GlassButton("Done", systemImage: "checkmark", fullWidth: true) {
                    coordinator.leave()
                }
            }
    }
}

// MARK: - Helpers
private extension LocalMultiplayerEndingView {
    var icon: String {
        coordinator.ending?.icon ?? "wifi.slash"
    }

    var title: String {
        coordinator.ending?.title ?? String(localized: "Connection Lost", bundle: .module)
    }

    var message: String {
        coordinator.ending?.message ?? String(localized: "Stay close, with Wi-Fi or Bluetooth on.", bundle: .module)
    }
}

// MARK: - Wording
/// How an early end reads, on the ending screen and, for the host whose room stays open, above its lobby.
extension LocalMatchEnding {
    var icon: String {
        switch self {
        case .gaveUp: "flag.fill"
        case .roomClosed: "door.left.hand.open"
        case .questionsFailed: "exclamationmark.triangle.fill"
        case .connectionLost: "wifi.slash"
        }
    }

    var title: String {
        switch self {
        case .gaveUp(let name): String(localized: "\(name) Gave Up", bundle: .module)
        case .roomClosed(let hostName): String(localized: "\(hostName) Closed the Room", bundle: .module)
        case .questionsFailed: String(localized: "Couldn't Start the Match", bundle: .module)
        case .connectionLost: String(localized: "Connection Lost", bundle: .module)
        }
    }

    var message: String {
        switch self {
        case .gaveUp:
            String(localized: "The match ended early, so it doesn't count.", bundle: .module)
        case .roomClosed:
            String(localized: "Join another room nearby, or open one yourself.", bundle: .module)
        case .questionsFailed:
            String(
                localized: "This phone couldn't load the host's questions. Update Geografy on every phone.",
                bundle: .module
            )
        case .connectionLost(let name):
            String(
                localized: "The connection to \(name) stayed down too long. Stay close, with Wi-Fi or Bluetooth on.",
                bundle: .module
            )
        }
    }
}
#endif
