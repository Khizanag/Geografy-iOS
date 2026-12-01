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
            multiplayerRooms,
        ]
    }
}

// MARK: - Notes
private extension BuildNotes {
    var multiplayerRooms: BuildNote {
        BuildNote(
            commit: "d7a394b4",
            title: "Multiplayer: Rooms for Up to 8",
            howToTest: """
                On one phone tap Open a Room and pick a game. The other phone lists it under Rooms Nearby with \
                the host, the game, and how many are in; tap it to join, then I'm Ready, and the host starts. \
                Mid-game, turn on Airplane Mode on the guest: the game pauses on both, and the host can Continue \
                Without. Turn it off: the guest finds the room again and the game carries on. At the end, the \
                host's Play Again takes both back to the room. Give Up as the guest: the host stays in its room.
                """,
            systemImage: "person.3.fill",
            color: DesignSystem.Color.teal
        ) {
            go.open(.multiplayer)
        }
    }
}
#endif
