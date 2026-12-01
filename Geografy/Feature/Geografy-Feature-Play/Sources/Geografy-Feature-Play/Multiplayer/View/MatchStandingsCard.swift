#if !os(tvOS)
import Geografy_Core_DesignSystem
import SwiftUI

/// Everyone's place in a match, final once it ends: those who played to the end first, best score first, the winners
/// crowned and this player marked, then whoever gave up or left, still listed with what they'd scored.
struct MatchStandingsCard: View {
    // MARK: - Properties
    let standings: [MatchStanding]
    /// A score as the game reads it, such as "7/10" or Pin Drop's points.
    let scoreText: (Int) -> String

    // MARK: - Body
    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            SectionHeaderView(title: "Standings", icon: "list.number")
            RowListCard(
                standings,
                dividerInset: RowListCardLayout.dividerInset(after: RowListCardLayout.iconBadgeWidth)
            ) { standing in
                row(standing)
            }
        }
    }
}

// MARK: - Subviews
private extension MatchStandingsCard {
    func row(_ standing: MatchStanding) -> some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            place(standing)
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
                Text(standing.name)
                    .font(DesignSystem.Font.headline)
                    .foregroundStyle(DesignSystem.Color.textPrimary)
                if let note = note(for: standing) {
                    Text(note)
                        .font(DesignSystem.Font.caption)
                        .foregroundStyle(DesignSystem.Color.textSecondary)
                }
            }
            Spacer(minLength: DesignSystem.Spacing.xs)
            Text(scoreText(standing.score))
                .font(DesignSystem.Font.headline)
                .monospacedDigit()
                .foregroundStyle(DesignSystem.Color.textPrimary)
        }
        .rowListCardRow()
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    func place(_ standing: MatchStanding) -> some View {
        Group {
            if standing.place == 1 {
                Image(systemName: "crown.fill")
                    .foregroundStyle(DesignSystem.Color.orange)
                    .accessibilityLabel("First")
            } else {
                Text(standing.place, format: .number)
                    .foregroundStyle(DesignSystem.Color.textSecondary)
            }
        }
        .font(DesignSystem.Font.headline)
        .frame(width: RowListCardLayout.iconBadgeWidth)
    }

    /// Who this is, and how their match went when it wasn't to the end, such as "You · Gave up".
    func note(for standing: MatchStanding) -> String? {
        let notes = [
            standing.isPlayer ? String(localized: "You", bundle: .module) : nil,
            progressNote(for: standing),
        ].compactMap(\.self)
        return notes.isEmpty ? nil : notes.joined(separator: " · ")
    }

    func progressNote(for standing: MatchStanding) -> String? {
        if standing.hasLeft { return String(localized: "Left early", bundle: .module) }
        if standing.hasGivenUp { return String(localized: "Gave up", bundle: .module) }
        if standing.isPlaying { return String(localized: "Still playing", bundle: .module) }
        return nil
    }
}
#endif
