#if !os(tvOS)
import Geografy_Core_DesignSystem
import Geografy_Core_Navigation
import Geografy_Core_Service
import SwiftUI

public struct LocalMultiplayerEntryScreen: View {
    // MARK: - Properties
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(AuthService.self) private var authService
    @Environment(CountryDataService.self) private var countryDataService
    @Environment(DatabaseManager.self) private var database
    @Environment(GeoJSONCache.self) private var geoJSONCache
    @Environment(Navigator.self) private var navigator

    // Created once the screen appears, not in its init, which re-runs on every parent render.
    @State private var coordinator: LocalMultiplayerCoordinator?
    @State private var appeared = false
    @State private var playerName = ""
    /// Decided once per visit, so the field doesn't vanish mid-visit after the first game saves the name.
    @State private var asksForName = false

    /// The game and settings a hosted match starts with, when opened from that game's setup page.
    private let preset: LocalMatchPreset?

    // MARK: - Init
    public init() {
        self.init(preset: nil)
    }

    init(preset: LocalMatchPreset?) {
        self.preset = preset
    }

    // MARK: - Body
    public var body: some View {
        extractedContent
            .animation(.easeInOut(duration: 0.3), value: coordinator?.state)
            .onAppear {
                if !appeared { asksForName = savedName.isEmpty }
                appeared = true
                if playerName.isEmpty { playerName = savedName }
                lookForRooms()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { coordinator?.sceneBecameActive() }
            }
            .onChange(of: coordinator?.state) { _, state in
                presentMatch(for: state)
            }
    }
}

// MARK: - Subviews
private extension LocalMultiplayerEntryScreen {
    var extractedContent: some View {
        Group {
            if let coordinator, isShowingMatch(coordinator) {
                // The room's lobby waits under the match, so the match closes back onto it.
                LocalMultiplayerLobbyScreen(coordinator: coordinator)
            } else if let coordinator, coordinator.state != .idle {
                LocalMultiplayerFlowView(coordinator: coordinator)
            } else {
                entryContent
            }
        }
    }

    var entryContent: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: DesignSystem.Spacing.xl) {
                heroSection
                if asksForName {
                    nameField
                }
                if let coordinator {
                    NearbyRoomsSection(coordinator: coordinator, canJoin: !trimmedName.isEmpty, onJoin: join)
                }
            }
            .padding(.horizontal, DesignSystem.Spacing.md)
            .padding(.vertical, DesignSystem.Spacing.lg)
            .readableContentWidth()
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .screenBackground()
        .navigationTitle("Multiplayer")
        .navigationBarTitleDisplayMode(.inline)
        .gameGuide(.multiplayer)
        .bottomActionBar { openRoomButton }
    }

    var heroSection: some View {
        VStack(spacing: DesignSystem.Spacing.lg) {
            IconBadge("antenna.radiowaves.left.and.right", color: Self.color, size: .hero)
                .symbolEffect(
                    .variableColor.iterative,
                    options: reduceMotion ? .nonRepeating : .repeating,
                    value: appeared
                )
                .accessibilityHidden(true)

            VStack(spacing: DesignSystem.Spacing.xs) {
                Text("Play Nearby")
                    .font(DesignSystem.Font.title)
                    .fontWeight(.bold)
                    .foregroundStyle(DesignSystem.Color.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(subtitle)
                    .font(DesignSystem.Font.subheadline)
                    .foregroundStyle(DesignSystem.Color.textSecondary)
                    .multilineTextAlignment(.center)
            }

            ViewThatFits {
                HStack(spacing: DesignSystem.Spacing.xs) { pills }
                VStack(spacing: DesignSystem.Spacing.xs) { pills }
            }
        }
        .frame(maxWidth: .infinity)
        .phaseEntrance()
    }

    @ViewBuilder
    var pills: some View {
        if let preset {
            InfoPill(preset.game.displayName, systemImage: preset.game.icon, style: .neutral)
        }
        InfoPill("Same Wi-Fi or Bluetooth", systemImage: "wifi", style: .neutral)
        if !asksForName {
            InfoPill("Playing as \(trimmedName)", systemImage: "person.fill", style: .neutral)
                .accessibilityHint("Change your name in Profile")
        }
    }

    var nameField: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
            EyebrowLabel("Your Name")
                .accessibilityHidden(true)
            FormField("Enter your name", text: $playerName)
                .textContentType(.nickname)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.words)
                .submitLabel(.done)
                .accessibilityLabel("Your name")
            Text("Everyone in the room sees this name. You can change it later in Profile.")
                .font(DesignSystem.Font.caption)
                .foregroundStyle(DesignSystem.Color.textSecondary)
        }
    }

    var openRoomButton: some View {
        GlassButton("Open a Room", systemImage: "plus", fullWidth: true, action: openRoom)
            .disabled(trimmedName.isEmpty || coordinator?.joiningRoom != nil)
            .accessibilityHint("Opens a room on this phone that friends nearby can join")
    }
}

// MARK: - Game Color
extension LocalMultiplayerEntryScreen {
    /// Multiplayer's color, the same as its Play tile, shared by every multiplayer screen.
    static let color = DesignSystem.Color.teal
}

// MARK: - Helpers
private extension LocalMultiplayerEntryScreen {
    /// From a game's setup page, hosting plays that game as it was set up.
    var subtitle: String {
        guard let preset else {
            return String(
                localized: "Open a room and pick the game, or join a room nearby. Up to 8 players.",
                bundle: .module
            )
        }
        return String(
            localized: "Open a room to play \(preset.game.displayName) as you set it up, or join a room nearby.",
            bundle: .module
        )
    }

    var trimmedName: String {
        playerName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The profile's name, unless it's still the default every new profile gets, which would give everyone in a
    /// room the same name.
    var savedName: String {
        guard let name = authService.currentProfile?.displayName, name != AuthService.defaultDisplayName else {
            return ""
        }
        return name
    }

    func lookForRooms() {
        if coordinator == nil {
            coordinator = LocalMultiplayerCoordinator(
                playerName: trimmedName,
                countryDataService: countryDataService,
                geoJSONCache: geoJSONCache
            )
        }
        guard coordinator?.state == .idle else { return }
        coordinator?.browseRooms()
    }

    func isShowingMatch(_ coordinator: LocalMultiplayerCoordinator) -> Bool {
        navigator.activeCover == Destination(PlayLocalRoute.multiplayerMatch(coordinator))
    }

    /// A match plays full screen, over the tab bar, from its countdown to its result, and closes once the room is
    /// back in its lobby or left. A room that ends early says why where it is.
    func presentMatch(for state: LocalMatchState?) {
        guard let coordinator else { return }
        let isShowing = isShowingMatch(coordinator)
        switch state {
        case .countdown, .playing, .finished:
            if !isShowing { navigator.cover(PlayLocalRoute.multiplayerMatch(coordinator)) }
        case .idle, .lobby, nil:
            if isShowing { navigator.dismiss() }
        case .disconnected:
            break
        }
    }

    func openRoom() {
        guard let coordinator = prepareToPlay() else { return }
        if let preset { coordinator.apply(preset) }
        coordinator.openRoom()
    }

    func join(_ listing: RoomListing) {
        prepareToPlay()?.join(listing)
    }

    /// Saves the name typed here to the profile, and hands it to the coordinator for the others to see.
    func prepareToPlay() -> LocalMultiplayerCoordinator? {
        let name = trimmedName
        guard !name.isEmpty, let coordinator else { return nil }
        if let profile = authService.currentProfile, profile.displayName != name {
            profile.displayName = name
            database.mainContext.saveOrLog()
        }
        coordinator.playerName = name
        return coordinator
    }
}
#endif
