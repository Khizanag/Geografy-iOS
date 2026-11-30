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
            multiplayerFromSetup,
            multiplayerRoundResults,
        ]
    }
}

// MARK: - Notes
private extension BuildNotes {
    var multiplayerFromSetup: BuildNote {
        BuildNote(
            commit: "e7a0cad7",
            title: "Multiplayer From Any Game",
            howToTest: """
                Open any game's setup, such as Speed Run on Europe, and tap the two-person button beside Start. \
                Host Game opens the lobby on that game with the same settings.
                """,
            systemImage: "person.2.fill",
            color: DesignSystem.Color.teal
        ) {
            go.open(.speedRun)
        }
    }

    var multiplayerRoundResults: BuildNote {
        BuildNote(
            commit: "56fcab7c",
            title: "Multiplayer: Who Got What",
            howToTest: """
                Both phones need this build. Finish a match in any game. Below the scores, every country, \
                question, pin, or word is grouped into Missed by Both, Only You, Only your friend, and Both of \
                You. Pin Drop groups by whose pin was closer and shows both scores.
                """,
            systemImage: "list.bullet",
            color: DesignSystem.Color.teal
        ) {
            go.open(.multiplayer)
        }
    }
}
#endif
