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
            barPressShade,
        ]
    }
}

// MARK: - Notes
private extension BuildNotes {
    var barPressShade: BuildNote {
        BuildNote(
            commit: "c631862b",
            title: "No Shade Behind the Start Bar",
            howToTest: """
                Open Speed Run's setup, scroll so a region card sits behind the bottom buttons, then press and \
                hold Multiplayer: the card behind the buttons stays as bright as before, with no dark band.
                """,
            systemImage: "rectangle.bottomhalf.inset.filled",
            color: DesignSystem.Color.blue
        ) {
            go.open(.speedRun)
        }
    }
}
#endif
