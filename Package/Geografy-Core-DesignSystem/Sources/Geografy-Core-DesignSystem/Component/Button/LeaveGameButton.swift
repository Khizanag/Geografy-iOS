import SwiftUI

/// The one way out of a running game: Give Up, named, in the leading toolbar slot, so nobody mistakes it for closing
/// a page. The screen confirms before ending, since giving up ends the game.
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
        // Words, not a symbol: a toolbar shows a labelled symbol as the symbol alone, and a flag reads as nothing.
        Button(String(localized: "Give Up", bundle: .module)) {
            pressCount += 1
            action()
        }
        .haptic(.impact(weight: .light), trigger: pressCount)
    }
}
