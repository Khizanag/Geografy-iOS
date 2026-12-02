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
            seaNeighborColors,
        ]
    }
}

// MARK: - Notes
private extension BuildNotes {
    var seaNeighborColors: BuildNote {
        BuildNote(
            commit: "52424a2f",
            title: "Sea Neighbors Get Their Own Colors",
            howToTest: """
                On the World Map, zoom in on Scandinavia: Norway and Denmark, across the Skagerrak, now have \
                different colors. Pick another palette from the More menu and check again; island neighbors in the \
                Caribbean and the Mediterranean differ more often too.
                """,
            systemImage: "paintpalette",
            color: DesignSystem.Color.blue
        ) {
            go.selectTab(.map)
        }
    }
}
#endif
