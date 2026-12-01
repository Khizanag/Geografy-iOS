import Geografy_Core_DesignSystem
import SwiftUI

/// Another player during a match: their name, their score, and what they're doing now, such as "Locked in". Every
/// game shows one per player, in a `MatchChipsRow` under its prompt.
struct MatchOpponentChip: View {
    // MARK: - Properties
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let name: String
    let score: String
    let status: String
    let systemImage: String

    // MARK: - Body
    var body: some View {
        Label("\(name) · \(score) · \(status)", systemImage: systemImage)
            .font(DesignSystem.Font.caption)
            .fontWeight(.semibold)
            .monospacedDigit()
            .lineLimit(1)
            .foregroundStyle(DesignSystem.Color.textPrimary)
            .padding(.horizontal, DesignSystem.Spacing.sm)
            .padding(.vertical, DesignSystem.Spacing.xs)
            .glassEffect(.regular, in: .capsule)
            .contentTransition(.numericText())
            .animation(reduceMotion ? nil : .smooth, value: "\(score)\(status)")
    }
}

/// Every other player's chip in one row: centred while they fit, and scrolling sideways once a room has more than the
/// width holds.
struct MatchChipsRow<Chips: View>: View {
    @ViewBuilder let chips: Chips

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: DesignSystem.Spacing.xs) { chips }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DesignSystem.Spacing.xs) { chips }
                    .padding(.horizontal, DesignSystem.Spacing.md)
            }
            .scrollClipDisabled()
        }
    }
}

/// What a rival is doing now, as a game words it, such as Locked in or Searching.
struct MatchRivalStatus {
    let text: String
    let systemImage: String

    /// A question-by-question game: answered this question yet, or still thinking.
    static func answering(hasAnswered: Bool) -> Self {
        hasAnswered
            ? Self(text: String(localized: "Answered", bundle: .module), systemImage: "checkmark.circle.fill")
            : Self(text: String(localized: "Thinking", bundle: .module), systemImage: "ellipsis.circle")
    }
}

/// Every rival in a match, one chip each, with the game's own score and status. Games show it under their prompt.
struct MatchRivalChips: View {
    let rivals: [MatchRival]
    let score: (MatchRival) -> String
    let status: (MatchRival) -> MatchRivalStatus

    var body: some View {
        MatchChipsRow {
            ForEach(rivals) { rival in
                let status = status(rival)
                MatchOpponentChip(
                    name: rival.name,
                    score: score(rival),
                    status: status.text,
                    systemImage: status.systemImage
                )
            }
        }
    }
}

/// Shown once this player has played every round and the match waits for everyone else.
struct MatchWaitingCard: View {
    let match: any LocalMatch

    var body: some View {
        Label(title, systemImage: "hourglass")
            .font(DesignSystem.Font.subheadline)
            .fontWeight(.semibold)
            .foregroundStyle(DesignSystem.Color.textPrimary)
            .frame(maxWidth: .infinity)
            .padding(DesignSystem.Spacing.md)
            .glassEffect(.regular, in: .rect(cornerRadius: DesignSystem.CornerRadius.large))
    }

    private var title: String {
        guard let name = match.finishWaitingName else {
            return String(localized: "Waiting for the result…", bundle: .module)
        }
        return String(localized: "Waiting for \(name) to finish…", bundle: .module)
    }
}
