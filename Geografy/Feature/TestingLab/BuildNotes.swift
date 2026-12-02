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
            pinDropAll,
        ]
    }
}

// MARK: - Notes
private extension BuildNotes {
    var pinDropAll: BuildNote {
        BuildNote(
            commit: "b7fa5fee",
            title: "Pin Drop Can Ask Every Country",
            howToTest: """
                Open Pin Drop and pick All under Rounds: the header says Every country, and Europe plays all 45. \
                The dashes under the country fold into one strip that still colors each round. In multiplayer, \
                both phones need this build.
                """,
            systemImage: "mappin.and.ellipse",
            color: DesignSystem.Color.orange
        ) {
            go.open(.pinDrop)
        }
    }
}
#endif
