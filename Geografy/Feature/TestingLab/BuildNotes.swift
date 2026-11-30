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
            multiplayerReconnect,
        ]
    }
}

// MARK: - Notes
private extension BuildNotes {
    var multiplayerReconnect: BuildNote {
        BuildNote(
            commit: "56386527",
            title: "Multiplayer: Stays Connected",
            howToTest: """
                Host a Speed Run with the map on and join from the other phone. The match no longer drops a few \
                seconds in. To test a drop, turn on Airplane Mode on one phone mid-game: both show Reconnecting \
                and the game pauses. Turn it off again: the phones find each other and the game carries on, \
                scores included. Joining also tries a few times before it says it couldn't.
                """,
            systemImage: "antenna.radiowaves.left.and.right",
            color: DesignSystem.Color.teal
        ) {
            go.open(.multiplayer)
        }
    }
}
#endif
