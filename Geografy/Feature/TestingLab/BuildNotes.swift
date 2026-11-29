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
            speedRunMatchMap,
        ]
    }
}

// MARK: - Notes
private extension BuildNotes {
    var speedRunMatchMap: BuildNote {
        BuildNote(
            commit: "a5b512e9",
            title: "Multiplayer: Same Speed Run Map",
            howToTest: """
                Both phones need this build. Host a match, pick Speed Run, and set Show Map under Game. The \
                guest's lobby says With map or No map, and both phones race with the same choice.
                """,
            systemImage: "map.fill",
            color: DesignSystem.Color.pink
        ) {
            go.open(.multiplayer)
        }
    }
}
#endif
