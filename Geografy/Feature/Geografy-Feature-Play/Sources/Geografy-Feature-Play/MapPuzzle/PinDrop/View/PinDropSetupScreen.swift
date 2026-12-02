import Geografy_Core_Common
import Geografy_Core_DesignSystem
import Geografy_Core_Navigation
import Geografy_Core_Service
import SwiftUI

/// Sets up a Pin Drop game: the region, how many rounds, and whether borders show.
public struct PinDropSetupScreen: View {
    // MARK: - Properties
    @Environment(Navigator.self) private var coordinator
    @Environment(CountryDataService.self) private var countryDataService
    @Environment(\.locale) private var locale

    @AppStorage("pinDrop_region") private var region: QuizRegion = .europe
    /// 0 stands for All, since a stored nil reads the same as nothing stored.
    @AppStorage("pinDrop_roundCount") private var storedRoundCount = 10
    @AppStorage("pinDrop_showsBorders") private var showsBorders = true

    // MARK: - Init
    public init() {}

    // MARK: - Body
    public var body: some View {
        scrollContent
            .screenBackground()
            .navigationTitle("Pin Drop")
            .navigationBarTitleDisplayMode(.inline)
            .gameGuide(.pinDrop)
            .bottomActionBar {
                ButtonRow {
                    MultiplayerSetupButton(preset: .pinDrop(configuration))
                    startButton
                }
            }
    }
}

// MARK: - Subviews
private extension PinDropSetupScreen {
    /// The game as it plays: a saved count that covers the whole region plays as All, and is kept for a bigger one.
    var configuration: PinDropConfiguration {
        let savedCount = storedRoundCount > 0 ? storedRoundCount : nil
        return PinDropConfiguration(
            region: region,
            roundCount: CountOptions.shown(savedCount, available: region.filter(countryDataService.countries).count),
            showsBorders: showsBorders
        )
    }

    var configurationBinding: Binding<PinDropConfiguration> {
        Binding {
            configuration
        } set: { new in
            if new.roundCount != configuration.roundCount {
                storedRoundCount = new.roundCount ?? 0
            }
            region = new.region
            showsBorders = new.showsBorders
        }
    }

    var scrollContent: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xl) {
                header
                PinDropSettingsSections(configuration: configurationBinding)
            }
            .padding(DesignSystem.Spacing.md)
            .readableContentWidth()
        }
        .sectionScrolling()
    }

    var header: some View {
        GameIntroHeader(
            title: "Pin Drop",
            subtitle: "We name a country, you find it on the map. A hit is a bullseye; the closer, the more you score.",
            systemImage: "mappin.and.ellipse",
            color: PinDropStyle.gameColor,
            facts: headerFacts
        )
    }

    var headerFacts: [GameIntroHeader.Fact] {
        // Facts take plain text, so it's looked up in the chosen language here.
        var facts = [
            GameIntroHeader.Fact(region.displayName, systemImage: "globe", showing: SetupSection.region),
            GameIntroHeader.Fact(roundsText, systemImage: "list.number", showing: SetupSection.game),
            GameIntroHeader.Fact(String(localized: "Bonus for speed", in: locale), systemImage: "bolt.fill"),
        ]
        let best = PinDropRecords().best(for: configuration)
        if best > 0 {
            let points = PinDropStyle.points(Double(best), locale: locale)
            let fact = GameIntroHeader.Fact(String(localized: "Best \(points)", in: locale), systemImage: "trophy.fill")
            facts.append(fact)
        }
        return facts
    }

    var roundsText: String {
        guard let roundCount = configuration.roundCount else {
            return String(localized: "Every country", in: locale)
        }
        return String(localized: "\(roundCount) rounds", in: locale)
    }

    var startButton: some View {
        GlassButton("Start", systemImage: "mappin.and.ellipse", fullWidth: true) {
            coordinator.cover(PlayLocalRoute.pinDropGame(configuration))
        }
    }
}
