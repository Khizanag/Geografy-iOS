import Geografy_Core_Common
import Geografy_Core_DesignSystem
import SwiftUI

public struct QuizTypingInputView: View {
    // MARK: - Properties
    public let question: QuizQuestion
    public let quizType: QuizType
    public let showFeedback: Bool
    public let isCorrectAnswer: Bool
    public let showAutocomplete: Bool
    public let countries: [Country]
    @Binding var typingInput: String
    @Binding var showHint: Bool
    @Binding var showFlagPreview: Bool
    public let onSubmit: () -> Void

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // MARK: - Body
    public var body: some View {
        mainContent
            .padding(.horizontal, DesignSystem.Spacing.md)
            .padding(.bottom, DesignSystem.Spacing.md)
    }
}

// MARK: - Subviews
private extension QuizTypingInputView {
    var mainContent: some View {
        VStack(spacing: 0) {
            promptSection
                .padding(.top, DesignSystem.Spacing.md)
            Spacer(minLength: DesignSystem.Spacing.lg)
            TypedAnswerInput(
                answer: correctAnswerText,
                showFeedback: showFeedback,
                isCorrect: isCorrectAnswer,
                suggestionPool: showAutocomplete ? countries : [],
                text: $typingInput,
                showHint: $showHint,
                onSubmit: onSubmit
            )
        }
    }
}

// MARK: - Prompt
private extension QuizTypingInputView {
    @ViewBuilder
    var promptSection: some View {
        switch quizType {
        case .flagQuiz:
            flagPrompt
        default:
            textPrompt(question.promptText, subject: question.promptSubject)
        }
    }

    var flagPrompt: some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            if let flagCode = question.promptFlag {
                Button { showFlagPreview = true } label: {
                    ZStack {
                        if !reduceTransparency {
                            RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.large, style: .continuous)
                                .fill(DesignSystem.Color.iconSecondary.opacity(DesignSystem.Opacity.tint))
                                .blur(radius: 24)
                                .padding(.horizontal, DesignSystem.Spacing.md)
                                .padding(.vertical, DesignSystem.Spacing.xs)
                        }

                        FlagView(countryCode: flagCode, height: 200)
                            .clipShape(
                                RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.large, style: .continuous)
                            )
                            .geoShadow(.elevated)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Mystery flag")
                .accessibilityHint("Opens the flag full screen")

                zoomHint
            }

            Text(question.promptText)
                .font(DesignSystem.Font.subheadline)
                .foregroundStyle(DesignSystem.Color.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.top, DesignSystem.Spacing.xxs)
        }
    }

    var zoomHint: some View {
        HStack(spacing: DesignSystem.Spacing.xxs) {
            Image(systemName: "arrow.up.left.and.arrow.down.right")
                .font(DesignSystem.Font.nano)
            Text("Tap to zoom")
                .font(DesignSystem.Font.caption2)
        }
        .foregroundStyle(DesignSystem.Color.textSecondary)
        .accessibilityHidden(true)
    }

    func textPrompt(_ text: String, subject: String?) -> some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            Text(text)
                .font(DesignSystem.Font.subheadline)
                .foregroundStyle(DesignSystem.Color.textSecondary)
                .multilineTextAlignment(.center)

            if let subject {
                Text(subject)
                    .font(DesignSystem.Font.roundedHeadline)
                    .foregroundStyle(DesignSystem.Color.textPrimary)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.8)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 3)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.horizontal, DesignSystem.Spacing.xs)
            }
        }
    }
}

// MARK: - Helpers
private extension QuizTypingInputView {
    var correctAnswerText: String {
        if let correctOption = question.options.first(where: { $0.id == question.correctOptionID }),
           let text = correctOption.text {
            return text
        }
        if quizType == .capitalQuiz {
            return question.correctCountry.capital
        }
        return question.correctCountry.name
    }
}
