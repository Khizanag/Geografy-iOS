#if !os(tvOS)
import Geografy_Core_Common
import Geografy_Core_DesignSystem
import Geografy_Core_Navigation
import SwiftUI

/// A finished match's rounds, grouped by who got each one, from this player's side: missed by everyone, only this
/// player, this player and others, only others, or everyone. Pin Drop groups by whose pin was closest, with every
/// player's points on each row.
struct MatchRoundSections: View {
    // MARK: - Properties
    @Environment(Navigator.self) private var navigator
    @Environment(\.locale) private var locale

    let rounds: [MatchRound]
    let game: LocalGame
    /// Everyone who played the match, in the room's order.
    let players: [RoomPlayer]
    let playerID: UUID

    // MARK: - Body
    var body: some View {
        LazyVStack(alignment: .leading, spacing: DesignSystem.Spacing.lg) {
            ForEach(MatchRound.Outcome.allCases, id: \.self) { outcome in
                let grouped = rounds.filter {
                    $0.outcome(for: playerID, among: playerIDs, comparesPoints: comparesPoints) == outcome
                }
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
                CountryRowListCard(countries, open: openCountry, subtitle: subtitle(for: outcome, in: rounds))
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
    var playerIDs: [UUID] { players.map(\.id) }
    var isPair: Bool { players.count == 2 }

    /// With two players, the other one's name; in a bigger room the others go unnamed in titles.
    var otherName: String {
        players.first { $0.id != playerID }?.name ?? String(localized: "Others", bundle: .module)
    }

    func title(for outcome: MatchRound.Outcome) -> String {
        switch (outcome, comparesPoints) {
        case (.nobody, _):
            pairOrGroup(
                String(localized: "Missed by Both", bundle: .module),
                String(localized: "Missed by Everyone", bundle: .module)
            )
        case (.onlyPlayer, false):
            String(localized: "Only You", bundle: .module)
        case (.playerAndOthers, false):
            String(localized: "You and Others", bundle: .module)
        case (.othersOnly, false):
            pairOrGroup(
                String(localized: "Only \(otherName)", bundle: .module),
                String(localized: "Only Others", bundle: .module)
            )
        case (.everyone, false):
            pairOrGroup(
                String(localized: "Both of You", bundle: .module),
                String(localized: "Everyone", bundle: .module)
            )
        case (.onlyPlayer, true):
            pairOrGroup(
                String(localized: "You Were Closer", bundle: .module),
                String(localized: "You Were Closest", bundle: .module)
            )
        case (.playerAndOthers, true):
            String(localized: "You Tied for Closest", bundle: .module)
        case (.othersOnly, true):
            pairOrGroup(
                String(localized: "\(otherName) Was Closer", bundle: .module),
                String(localized: "Others Were Closer", bundle: .module)
            )
        case (.everyone, true):
            String(localized: "Tied", bundle: .module)
        }
    }

    /// Two players read as a pair, such as Both of You; a bigger room as a group, such as Everyone.
    func pairOrGroup(_ pair: String, _ group: String) -> String {
        isPair ? pair : group
    }

    func icon(for outcome: MatchRound.Outcome) -> String {
        switch outcome {
        case .nobody: "xmark.circle"
        case .onlyPlayer: "person"
        case .playerAndOthers, .othersOnly: "person.2"
        case .everyone: pairOrGroup("person.2", "person.3")
        }
    }

    /// Pin Drop gives every player's points; in a bigger room, a shared round names who else got it.
    func subtitle(for outcome: MatchRound.Outcome, in rounds: [MatchRound]) -> ((Country) -> String?)? {
        guard comparesPoints || (!isPair && (outcome == .playerAndOthers || outcome == .othersOnly)) else {
            return nil
        }
        let byCode = Dictionary(rounds.compactMap { round in round.country.map { ($0.code, round) } }) { first, _ in
            first
        }
        return { country in
            guard let round = byCode[country.code] else { return nil }
            return comparesPoints ? pointsLine(round) : scorersLine(round)
        }
    }

    func pointsLine(_ round: MatchRound) -> String {
        players.map { player in
            let points = PinDropStyle.points(Double(round.points[player.id] ?? 0), locale: locale)
            let name = player.id == playerID ? String(localized: "You", bundle: .module) : player.name
            return "\(name) \(points)"
        }
        .joined(separator: " · ")
    }

    func scorersLine(_ round: MatchRound) -> String {
        players
            .filter { $0.id != playerID && round.winners(among: playerIDs, comparesPoints: false).contains($0.id) }
            .map(\.name)
            .formatted(.list(type: .and).locale(locale))
    }

    func openCountry(_ country: Country) {
        navigator.sheet(CountryRoute.countryDetail(country))
    }
}
#endif
