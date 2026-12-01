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
            giveUpInMatch,
            giveUpButton,
            speedRunKeyboard,
        ]
    }
}

// MARK: - Notes
private extension BuildNotes {
    var giveUpInMatch: BuildNote {
        BuildNote(
            commit: "3956b461",
            title: "Full-Screen Matches, Give Up Without Ending Them",
            howToTest: """
                Start a match from a room: it covers the whole screen, with no tab bar under it. Give Up on one \
                phone: it shows You Gave Up with the standings changing live, while the other phone plays on and \
                sees Gave Up on its rival chip. Give Up on the last phone too: both get the final result, the \
                round lists included. The host's Play Again closes the match back onto the room's lobby.
                """,
            systemImage: "flag.fill",
            color: DesignSystem.Color.teal
        ) {
            go.open(.multiplayer)
        }
    }

    var giveUpButton: BuildNote {
        BuildNote(
            commit: "519fe881",
            title: "Give Up, in Words",
            howToTest: """
                Start any game, such as Speed Run or a Quiz: the top-left button now reads Give Up instead of a \
                bare close mark, and still asks before ending the game.
                """,
            systemImage: "text.badge.xmark",
            color: DesignSystem.Color.orange
        ) {
            go.open(.speedRun)
        }
    }

    var speedRunKeyboard: BuildNote {
        BuildNote(
            commit: "b7623e90",
            title: "Speed Run: Done Hides the Keyboard",
            howToTest: """
                In Speed Run, type a name that isn't a country and tap the keyboard's checkmark: the keyboard goes \
                away and the field says why it didn't count. Tap the field: the keyboard comes back.
                """,
            systemImage: "keyboard.chevron.compact.down",
            color: DesignSystem.Color.pink
        ) {
            go.open(.speedRun)
        }
    }
}
#endif
