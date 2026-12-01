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
            giveUpFlag,
        ]
    }
}

// MARK: - Notes
private extension BuildNotes {
    var giveUpFlag: BuildNote {
        BuildNote(
            commit: "1b4e6572",
            title: "Give Up Is a Flag",
            howToTest: """
                Start any game, such as Speed Run: the top-left button is a flag, not words, and still asks \
                before ending the game. With VoiceOver on, it reads Give Up.
                """,
            systemImage: "flag",
            color: DesignSystem.Color.orange
        ) {
            go.open(.speedRun)
        }
    }
}
#endif
