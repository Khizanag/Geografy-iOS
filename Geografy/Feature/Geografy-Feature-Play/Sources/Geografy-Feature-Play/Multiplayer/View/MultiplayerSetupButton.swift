#if !os(tvOS)
import Geografy_Core_DesignSystem
import Geografy_Core_Navigation
import SwiftUI

/// Beside a game's Start button: plays the game as set up against a nearby phone (article 107), so a match
/// doesn't have to start from Multiplayer.
struct MultiplayerSetupButton: View {
    // MARK: - Properties
    @Environment(Navigator.self) private var navigator

    let preset: LocalMatchPreset

    // MARK: - Body
    var body: some View {
        GlassButton("Multiplayer", systemImage: "person.2.fill", role: .secondary, showsTitle: false) {
            navigator.push(PlayLocalRoute.multiplayer(preset))
        }
        .accessibilityHint("Plays this game against a nearby phone")
    }
}
#endif
