#if !os(tvOS)
import Geografy_Core_Common
import Geografy_Core_DesignSystem
import Geografy_Core_Navigation
import SwiftUI

/// A finished match's rounds, grouped by who got each one: missed by both, only one player, or both. Pin Drop
/// groups by whose pin was closer, with both scores on every row.
struct MatchRoundSections: View {
    // MARK: - Properties
    @Environment(Navigator.self) private var navigator
    @Environment(\.locale) private var locale

    let rounds: [MatchRound]
    let game: LocalGame
    let opponentName: String

    // MARK: - Body
    var body: some View {
        LazyVStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
            ForEach(MatchRound.Outcome.allCases, id: \.self) { outcome in
                let grouped = rounds.filter { $0.outcome(comparesPoints: comparesPoints) == outcome }
                if !grouped.isEmpty {
                    section(outcome, rounds: grouped)
                }
            }
        }
    }
}

// MARK: - Subviews
private extension MatchRoundSections {
    func section(_ outcome: MatchRound.Outcome, rounds: [MatchRound]) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            SectionHeaderView(title: "\(title(for: outcome)) · \(rounds.count)", icon: icon(for: outcome))
            let countries = rounds.compactMap(\.country)
            if countries.count == rounds.count {
                CountryRowListCard(countries, open: openCountry, subtitle: subtitle(in: rounds))
            } else {
                words(rounds)
            }
        }
    }

    /// Words aren't countries to open, so they read as a block of labels.
    func words(_ rounds: [MatchRound]) -> some View {
        CardView {
            FlowLayout(spacing: DesignSystem.Spacing.xs) {
                ForEach(rounds) { round in
                    InfoPill(round.title, style: .neutral)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(DesignSystem.Spacing.md)
        }
    }
}

// MARK: - Helpers
private extension MatchRoundSections {
    var comparesPoints: Bool { game == .pinDrop }

    func title(for outcome: MatchRound.Outcome) -> String {
        switch (outcome, comparesPoints) {
        case (.neither, _): String(localized: "Missed by Both", bundle: .module)
        case (.onlyPlayer, false): String(localized: "Only You", bundle: .module)
        case (.onlyOpponent, false): String(localized: "Only \(opponentName)", bundle: .module)
        case (.both, false): String(localized: "Both of You", bundle: .module)
        case (.onlyPlayer, true): String(localized: "You Were Closer", bundle: .module)
        case (.onlyOpponent, true): String(localized: "\(opponentName) Was Closer", bundle: .module)
        case (.both, true): String(localized: "Tied", bundle: .module)
        }
    }

    func icon(for outcome: MatchRound.Outcome) -> String {
        switch outcome {
        case .neither: "xmark.circle"
        case .onlyPlayer, .onlyOpponent: "person"
        case .both: "person.2"
        }
    }

    /// Pin Drop's points per pin; the other games' groups already say it all.
    func subtitle(in rounds: [MatchRound]) -> ((Country) -> String?)? {
        guard comparesPoints else { return nil }
        let byCode = Dictionary(rounds.compactMap { round in round.country.map { ($0.code, round) } }) { first, _ in
            first
        }
        return { country in
            guard let round = byCode[country.code] else { return nil }
            let player = PinDropStyle.points(Double(round.playerPoints ?? 0), locale: locale)
            let opponent = PinDropStyle.points(Double(round.opponentPoints ?? 0), locale: locale)
            return String(localized: "You \(player) · \(opponentName) \(opponent)", bundle: .module)
        }
    }

    func openCountry(_ country: Country) {
        navigator.sheet(CountryRoute.countryDetail(country))
    }
}
#endif
