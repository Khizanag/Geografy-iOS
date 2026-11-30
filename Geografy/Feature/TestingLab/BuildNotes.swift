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
            speedRunMapZoom,
        ]
    }
}

// MARK: - Notes
private extension BuildNotes {
    var speedRunMapZoom: BuildNote {
        BuildNote(
            commit: "26a2145b",
            title: "Speed Run: Zoom the Map",
            howToTest: """
                Turn on Show Map in Speed Run's setup and start a run. Pinch the map to zoom, drag to move \
                around, and double-tap to zoom in or back out. The button at the map's corner shows the whole \
                map again. The keyboard stays up the whole time.
                """,
            systemImage: "plus.magnifyingglass",
            color: DesignSystem.Color.pink
        ) {
            go.open(.speedRun)
        }
    }
}
#endif
