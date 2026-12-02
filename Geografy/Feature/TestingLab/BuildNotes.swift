#if DEBUG
import Geografy_Core_DesignSystem
import SwiftUI
import TestingLab

/// Ways into the app for this build's notes, so each change can open where it is.
struct BuildNoteRoutes {
    let open: @MainActor (HubItem) -> Void
    let selectTab: @MainActor (AppTab) -> Void
    let showLevelUp: @MainActor () -> Void
    /// For changes only Testing Mode shows.
    let enableTestingMode: @MainActor () -> Void
    let showFirstRun: @MainActor () -> Void
}

// MARK: - This Build
/// The changes to try in this build, newest first. Rewritten with every build handed over for testing, so it lists
/// only what that build adds.
struct BuildNotes {
    let go: BuildNoteRoutes

    var current: [BuildNote] {
        [
            tinyCountryDots,
        ]
    }
}

// MARK: - Notes
private extension BuildNotes {
    var tinyCountryDots: BuildNote {
        BuildNote(
            commit: "9bb2233e",
            title: "Tiny Countries Show as Dots",
            howToTest: """
                On the World Map, zoom in on Italy: the Vatican, San Marino, Monaco, and Liechtenstein show as \
                small dots in their own colors. Tap beside the Vatican's dot to select it. Zoomed out to the \
                whole world, the dots go away.
                """,
            systemImage: "smallcircle.filled.circle",
            color: DesignSystem.Color.blue
        ) {
            go.selectTab(.map)
        }
    }
}
#endif
