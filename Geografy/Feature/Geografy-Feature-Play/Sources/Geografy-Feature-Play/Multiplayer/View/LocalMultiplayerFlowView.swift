#if !os(tvOS)
import Geografy_Core_DesignSystem
import SwiftUI

/// A room from lobby to result. The system back button is hidden throughout: leaving goes through Close in the lobby
/// or Give Up in a match, confirmed while anyone else would be affected, so the other phones are told.
struct LocalMultiplayerFlowView: View {
    // MARK: - Properties
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Bindable var coordinator: LocalMultiplayerCoordinator

    @State private var isConfirmingExit = false

    // MARK: - Body
    var body: some View {
        content
            .disabled(isCovered)
            .accessibilityHidden(isCovered)
            .overlay { cover }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: isCovered)
            .haptic(trigger: isCovered) { _, isCovered in
                isCovered ? .warning : .success
            }
            .navigationBarBackButtonHidden()
            .toolbar { exitToolbar }
            .alert(exitTitle, isPresented: $isConfirmingExit) {
                Button(exitButtonTitle, role: .destructive) { coordinator.leave() }
                Button(stayButtonTitle, role: .cancel) {}
            } message: {
                Text(exitMessage)
            }
    }
}

// MARK: - Subviews
private extension LocalMultiplayerFlowView {
    @ViewBuilder
    var content: some View {
        switch coordinator.state {
        case .idle:
            EmptyView()
        case .lobby:
            LocalMultiplayerLobbyScreen(coordinator: coordinator)
        case .countdown:
            LocalMultiplayerCountdownView(coordinator: coordinator)
        case .playing:
            matchScreen
        case .finished:
            LocalMultiplayerResultScreen(coordinator: coordinator)
        case .disconnected:
            LocalMultiplayerEndingView(coordinator: coordinator)
        }
    }

    /// Each game plays a match on its own screen, given the match to report to and what the host picked.
    @ViewBuilder
    var matchScreen: some View {
        switch coordinator.activeGame {
        case .quiz:
            LocalMultiplayerMatchScreen(coordinator: coordinator)
        case .mapPuzzle:
            MapPuzzleScreen(
                continent: coordinator.activeMapPuzzleContinent,
                questionCount: .ten,
                match: coordinator,
                matchRounds: coordinator.mapPuzzleRounds
            )
        case .pinDrop:
            PinDropScreen(
                configuration: coordinator.activePinDropConfiguration,
                match: coordinator,
                matchCountryCodes: coordinator.pinDropCountryCodes
            )
        case .speedRun:
            SpeedRunSessionScreen(
                region: coordinator.activeRegion,
                match: coordinator,
                matchShowsMap: coordinator.activeSpeedRunShowsMap
            )
        case .wordSearch:
            if let puzzle = coordinator.wordSearchPuzzle {
                WordSearchGameScreen(theme: puzzle.theme, match: coordinator, matchPuzzle: puzzle)
            }
        }
    }

    /// Over everything while this phone's link is down; over a match while someone else's is.
    @ViewBuilder
    var cover: some View {
        if coordinator.isReconnecting, let room = coordinator.room {
            RoomReconnectingView(roomTitle: room.title) { coordinator.leave() }
                .transition(.opacity)
        } else if let room = coordinator.room, room.isPaused {
            MatchWaitingForPlayersView(
                names: room.reconnectingPlayers.map(\.name),
                onContinue: coordinator.isHost ? { coordinator.continueWithoutMissingPlayers() } : nil
            )
            .transition(.opacity)
        }
    }

    @ToolbarContentBuilder
    var exitToolbar: some ToolbarContent {
        switch coordinator.state {
        case .lobby:
            ToolbarItem(placement: .topBarLeading) {
                Button("Close", systemImage: "xmark", action: close)
            }
        case .countdown, .playing:
            ToolbarItem(placement: .topBarLeading) {
                LeaveGameButton { isConfirmingExit = true }
            }
        case .idle, .finished, .disconnected:
            ToolbarItem(placement: .topBarLeading) { EmptyView() }
        }
    }
}

// MARK: - Helpers
private extension LocalMultiplayerFlowView {
    var isCovered: Bool {
        coordinator.isReconnecting || coordinator.room?.isPaused == true
    }

    var isInMatch: Bool {
        coordinator.room?.isInMatch == true
    }

    var hostName: String {
        coordinator.room?.host?.name ?? String(localized: "The host", bundle: .module)
    }

    /// A room with nobody else in it closes without asking.
    func close() {
        if (coordinator.room?.players.count ?? 0) > 1 {
            isConfirmingExit = true
        } else {
            coordinator.leave()
        }
    }

    var exitTitle: LocalizedStringKey {
        if isInMatch { return "Give Up?" }
        return coordinator.isHost ? "Close the Room?" : "Leave the Room?"
    }

    var exitMessage: String {
        let others = coordinator.rivals
        if isInMatch, coordinator.isHost {
            return String(localized: "The match ends for everyone, and they see that you gave up.", bundle: .module)
        }
        if isInMatch, others.count > 1 {
            return String(localized: "You leave the match, and the others play on without you.", bundle: .module)
        }
        if isInMatch {
            let name = others.first?.name ?? hostName
            return String(localized: "The match ends, and \(name) sees that you gave up.", bundle: .module)
        }
        if coordinator.isHost {
            return String(localized: "Everyone in it goes back to the list of rooms.", bundle: .module)
        }
        return String(localized: "\(hostName) sees that you left.", bundle: .module)
    }

    var exitButtonTitle: LocalizedStringKey {
        if isInMatch { return "Give Up" }
        return coordinator.isHost ? "Close Room" : "Leave"
    }

    var stayButtonTitle: LocalizedStringKey {
        isInMatch ? "Keep Playing" : "Stay"
    }
}
#endif
