import SwiftUI

/// The one way out of a running game: a flag named Give Up in the leading toolbar slot, never Close's ✕, which reads
/// as closing a page. The toolbar shows the symbol on iPhone and the name where there's room; VoiceOver reads the
/// name. The screen confirms before ending, since giving up ends the game.
public struct LeaveGameButton: View {
    // MARK: - Properties
    @State private var pressCount = 0

    private let action: () -> Void

    // MARK: - Init
    public init(action: @escaping () -> Void) {
        self.action = action
    }

    // MARK: - Body
    public var body: some View {
        Button {
            pressCount += 1
            action()
        } label: {
            Label(String(localized: "Give Up", bundle: .module), systemImage: "flag")
        }
        .haptic(.impact(weight: .light), trigger: pressCount)
    }
}
