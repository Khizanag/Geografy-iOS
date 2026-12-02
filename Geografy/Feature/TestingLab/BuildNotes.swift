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
            countsBelowWhatThereIs,
        ]
    }
}

// MARK: - Notes
private extension BuildNotes {
    var countsBelowWhatThereIs: BuildNote {
        BuildNote(
            commit: "145759f9",
            title: "Only Counts That Change Something",
            howToTest: """
                Open Flashcards and pick South America: Cards no longer offers 20 when fewer are due, and with 10 \
                or fewer due it just says All Due. In Pin Drop, pick 15 rounds in Europe, then South America: 15 \
                goes and All is picked; back in Europe, 15 is picked again.
                """,
            systemImage: "slider.horizontal.3",
            color: DesignSystem.Color.purple
        ) {
            go.open(.srsStudy)
        }
    }
}
#endif
