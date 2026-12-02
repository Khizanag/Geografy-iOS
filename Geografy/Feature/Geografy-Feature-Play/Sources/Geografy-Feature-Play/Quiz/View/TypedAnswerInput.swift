import Geografy_Core_Common
import Geografy_Core_DesignSystem
import SwiftUI

/// The typed half of a question, shared by every game that takes a typed name: the hint, the field, the names
/// offered while typing, and the right answer once a wrong one is checked. The question above it is the game's own.
struct TypedAnswerInput: View {
    // MARK: - Properties
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The right answer, for the hint's first letters and the reveal after a wrong one.
    let answer: String
    let showFeedback: Bool
    let isCorrect: Bool
    /// The countries offered as the player types; empty offers none.
    let suggestionPool: [Country]
    /// Off where the game names the answer itself, as Map Puzzle does under its map.
    var revealsAnswer = true
    @Binding var text: String
    @Binding var showHint: Bool
    let onSubmit: () -> Void

    @State private var suggestions: [Country] = []
    @State private var foldedNames: [String] = []

    @FocusState private var isFocused: Bool

    // MARK: - Body
    var body: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                hintButton
                Spacer()
            }

            if revealsAnswer, showFeedback, !isCorrect {
                correctAnswerLabel
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.9).combined(with: .opacity))
            }

            if !suggestions.isEmpty, isFocused, !showFeedback {
                suggestionsList
            }

            field
        }
        .onAppear { isFocused = true }
        // Put away while the answer shows, and back for the next question when the view stays on screen.
        .onChange(of: showFeedback) { _, isShowing in
            isFocused = !isShowing
        }
        .onChange(of: text) { _, newValue in
            updateSuggestions(for: newValue)
        }
    }
}

// MARK: - Subviews
private extension TypedAnswerInput {
    var field: some View {
        AnswerField(
            String(localized: "Type your answer", bundle: .module, in: locale),
            text: $text,
            isFocused: $isFocused,
            feedback: feedback,
            onSubmit: onSubmit
        )
        .disabled(showFeedback)
    }

    var suggestionsList: some View {
        CardView {
            VStack(spacing: 0) {
                ForEach(suggestions) { country in
                    Button {
                        text = country.name
                        isFocused = false
                        onSubmit()
                    } label: {
                        CountryListRow(country: country)
                            .padding(.horizontal, DesignSystem.Spacing.sm)
                            .padding(.vertical, DesignSystem.Spacing.xs)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    var correctAnswerLabel: some View {
        InfoPill(answer, systemImage: "checkmark", style: .tinted(DesignSystem.Color.success))
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Correct answer: \(answer)")
    }

    var hintButton: some View {
        Button {
            withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.7)) {
                showHint.toggle()
            }
        } label: {
            HStack(spacing: DesignSystem.Spacing.xxs) {
                Image(systemName: showHint ? "lightbulb.fill" : "lightbulb")
                    .font(DesignSystem.Font.caption)
                    .accessibilityHidden(true)
                Text(showHint ? hintText : "Hint")
                    .font(DesignSystem.Font.caption)
                    .fontWeight(.medium)
                    .contentTransition(.opacity)
            }
            .foregroundStyle(DesignSystem.Color.textPrimary)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.capsule)
        .disabled(showFeedback)
        .accessibilityLabel(showHint ? "Hint: \(hintText)" : "Hint")
        .accessibilityHint(showHint ? "" : "Shows the first letters of the answer")
        .haptic(.selection, trigger: showHint)
    }
}

// MARK: - Suggestions
private extension TypedAnswerInput {
    func updateSuggestions(for input: String) {
        guard !suggestionPool.isEmpty, !input.isEmpty else {
            suggestions = []
            return
        }
        if foldedNames.count != suggestionPool.count {
            foldedNames = suggestionPool.map { Self.fold($0.name) }
        }
        let query = Self.fold(input)
        suggestions = Array(
            zip(suggestionPool, foldedNames)
                .lazy
                .filter { $0.1.contains(query) }
                .prefix(5)
                .map(\.0)
        )
    }

    static func fold(_ text: String) -> String {
        text.lowercased()
            .folding(options: .diacriticInsensitive, locale: .current)
    }
}

// MARK: - Helpers
private extension TypedAnswerInput {
    var feedback: AnswerField.Feedback {
        guard showFeedback else { return .none }
        return isCorrect ? .correct : .incorrect
    }

    var hintText: String {
        guard answer.count >= 2 else { return answer }
        return String(answer.prefix(2)) + "..."
    }
}
