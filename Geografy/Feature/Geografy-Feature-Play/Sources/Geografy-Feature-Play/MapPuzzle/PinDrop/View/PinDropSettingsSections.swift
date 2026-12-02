import Geografy_Core_Common
import Geografy_Core_DesignSystem
import SwiftUI

/// Pin Drop's choices: the region, then the rounds and whether borders show.
/// The solo setup and the multiplayer lobby both use it.
struct PinDropSettingsSections: View {
    // MARK: - Properties
    @Binding var configuration: PinDropConfiguration

    // MARK: - Body
    var body: some View {
        regionSection
        optionsSection
    }
}

// MARK: - Subviews
private extension PinDropSettingsSections {
    var regionSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            SectionHeaderView(title: "Region")
                .id(SetupSection.region)
            RegionPicker(selectedRegion: $configuration.region, color: PinDropStyle.gameColor)
        }
    }

    var optionsSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            SectionHeaderView(title: "Game")
                .id(SetupSection.game)
            CardView {
                VStack(spacing: DesignSystem.Spacing.md) {
                    OptionPickerRow(
                        "Rounds",
                        selection: roundOption,
                        options: PinDropConfiguration.roundCounts.map(RoundOption.init)
                    ) { $0.title }
                    Divider()
                    bordersToggle
                }
                .padding(DesignSystem.Spacing.md)
            }
        }
    }

    var bordersToggle: some View {
        Toggle(isOn: $configuration.showsBorders.animation()) {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
                Text("Show Borders")
                    .font(DesignSystem.Font.body)
                    .foregroundStyle(DesignSystem.Color.textPrimary)
                Text(
                    configuration.showsBorders
                        ? "Countries are outlined and tinted apart"
                        : "Only coastlines. Harder, with its own record"
                )
                    .font(DesignSystem.Font.caption)
                    .foregroundStyle(DesignSystem.Color.textSecondary)
                    .contentTransition(.opacity)
            }
        }
        .tint(PinDropStyle.gameColor)
    }
}

// MARK: - Round Option
private extension PinDropSettingsSections {
    /// A round count as a picker option, which needs to be identifiable. No count is All.
    struct RoundOption: Hashable, Identifiable {
        let count: Int?

        var id: Int? { count }

        var title: String {
            count.map(String.init) ?? String(localized: "All", bundle: .module)
        }
    }

    var roundOption: Binding<RoundOption> {
        Binding {
            RoundOption(count: configuration.roundCount)
        } set: { option in
            configuration.roundCount = option.count
        }
    }
}
