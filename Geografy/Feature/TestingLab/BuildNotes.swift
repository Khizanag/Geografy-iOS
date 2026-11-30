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
            mapPuzzleZoom,
            continentMenu,
        ]
    }
}

// MARK: - Notes
private extension BuildNotes {
    var mapPuzzleZoom: BuildNote {
        BuildNote(
            commit: "d124fa1c",
            title: "Map Puzzle: Zoom the Map",
            howToTest: """
                Start a Map Puzzle on a crowded continent such as Europe. Pinch the map to zoom, drag to move \
                around, and double-tap to zoom in or back out. The button at the map's corner shows the whole \
                map again, and the next country starts with the whole map.
                """,
            systemImage: "plus.magnifyingglass",
            color: DesignSystem.Color.purple
        ) {
            go.open(.mapPuzzle)
        }
    }

    var continentMenu: BuildNote {
        BuildNote(
            commit: "176e3995",
            title: "Continent Menus",
            howToTest: """
                In Timeline, open the continent filter: All Continents sits above a line, and every icon is the \
                colour of its name, even after you pick a continent. Countries and Favorites' filter menus show \
                the same Continent choices.
                """,
            systemImage: "globe.americas",
            color: DesignSystem.Color.indigo
        ) {
            go.open(.timeline)
        }
    }
}
#endif
