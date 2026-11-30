#if !os(tvOS)
import Geografy_Core_DesignSystem
import Geografy_Core_Service
import SwiftUI

public struct LocalMultiplayerEntryScreen: View {
    // MARK: - Properties
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(AuthService.self) private var authService
    @Environment(CountryDataService.self) private var countryDataService
    @Environment(DatabaseManager.self) private var database
    @Environment(GeoJSONCache.self) private var geoJSONCache

    // Created on each Host or Join tap: building one opens a peer identity under the name typed here, so the
    // screen's init (re-run on every parent render) must not.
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
            }
    }
}

// MARK: - Subviews
private extension LocalMultiplayerEntryScreen {
    var extractedContent: some View {
        Group {
            if let coordinator, coordinator.state != .idle {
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
            }
            .padding(.horizontal, DesignSystem.Spacing.md)
            .padding(.vertical, DesignSystem.Spacing.lg)
            .readableContentWidth()
            .containerRelativeFrame(.vertical, alignment: .center) { length, _ in
                max(length - DesignSystem.Spacing.xl, 0)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .screenBackground()
        .navigationTitle("Multiplayer")
        .navigationBarTitleDisplayMode(.inline)
        .gameGuide(.multiplayer)
        .bottomActionBar { roleButtons }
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
            InfoPill(preset.game.name, systemImage: preset.game.systemImage, style: .neutral)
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
            Text("The other player sees this name. You can change it later in Profile.")
                .font(DesignSystem.Font.caption)
                .foregroundStyle(DesignSystem.Color.textSecondary)
        }
    }

    var roleButtons: some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            GlassButton("Host Game", systemImage: "antenna.radiowaves.left.and.right", fullWidth: true) {
                start(hosting: true)
            }
            GlassButton("Join Game", systemImage: "magnifyingglass", role: .secondary, fullWidth: true) {
                start(hosting: false)
            }
        }
        .disabled(trimmedName.isEmpty)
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
                localized: "One of you hosts and picks the game. The other joins from their phone.",
                bundle: .module
            )
        }
        return String(
            localized: "Host to play \(preset.game.name) as you set it up, or join a game on a friend's phone.",
            bundle: .module
        )
    }

    var trimmedName: String {
        playerName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The profile's name, unless it's still the default every new profile gets, which would give both players
    /// the same name.
    var savedName: String {
        guard let name = authService.currentProfile?.displayName, name != AuthService.defaultDisplayName else {
            return ""
        }
        return name
    }

    func start(hosting: Bool) {
        let name = trimmedName
        guard !name.isEmpty else { return }
        if let profile = authService.currentProfile, profile.displayName != name {
            profile.displayName = name
            database.mainContext.saveOrLog()
        }
        let created = LocalMultiplayerCoordinator(
            playerName: name,
            countryDataService: countryDataService,
            geoJSONCache: geoJSONCache
        )
        coordinator = created
        if hosting {
            if let preset { created.apply(preset) }
            created.startHosting()
        } else {
            created.startBrowsing()
        }
    }
}
#endif
