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
            mapPuzzleTyping,
        ]
    }
}

// MARK: - Notes
private extension BuildNotes {
    var mapPuzzleTyping: BuildNote {
        BuildNote(
            commit: "6cb2b7c4",
            title: "Type the Name in Map Puzzle",
            howToTest: """
                Open Map Puzzle and set Answer Mode to Typing under Game. Each round, type the highlighted \
                country's name: "czechia", "turkiye", and names without accents count. A wrong name turns red and \
                the right one shows under the map. Typing pays 1.5× XP. Open a Multiplayer room from setup: the \
                lobby says Typing and every phone plays it.
                """,
            systemImage: "keyboard",
            color: DesignSystem.Color.purple
        ) {
            go.open(.mapPuzzle)
        }
    }
}
#endif
