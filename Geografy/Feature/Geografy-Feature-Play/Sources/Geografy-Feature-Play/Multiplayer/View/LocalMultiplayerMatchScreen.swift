#if !os(tvOS)
import Geografy_Core_Common
import Geografy_Core_DesignSystem
import Geografy_Core_Service
import SwiftUI

/// A multiplayer question, drawn by the same question view as a solo quiz: the prompt above, the answers at the
/// bottom within thumb reach. The chips on top keep everyone's score and show who has answered.
public struct LocalMultiplayerMatchScreen: View {
    // MARK: - Properties
    @Environment(SoundService.self) private var soundService
    @Environment(FlashcardService.self) private var flashcardService

    @Bindable var coordinator: LocalMultiplayerCoordinator

    @State private var selectedOptionID: UUID?
    @State private var checkedAnswer: CheckedAnswer?
    @State private var showFlagPreview = false

    // MARK: - Body
    public var body: some View {
        VStack(spacing: DesignSystem.Spacing.xs) {
            scoreBar
            progressBar
            questionContent
        }
        .screenBackground()
        .navigationTitle(coordinator.activeQuizType.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: coordinator.questionIndex) {
            selectedOptionID = nil
        }
        .zoomableViewer(isPresented: $showFlagPreview, title: nil) {
            if let flagCode = currentQuestion?.promptFlag {
                ZoomableFlagView(countryCode: flagCode) { showFlagPreview = false }
            }
        }
        .answerHaptic(checkedAnswer)
    }
}

// MARK: - Score Bar
private extension LocalMultiplayerMatchScreen {
    /// The question count, then a chip for this player and one for everyone else, as every game shows players.
    var scoreBar: some View {
        VStack(spacing: DesignSystem.Spacing.xs) {
            QuestionCounterPill(current: coordinator.questionIndex + 1, total: coordinator.questions.count)
            MatchChipsRow {
                chip(
                    name: String(localized: "You", bundle: .module),
                    score: coordinator.playerScore,
                    hasAnswered: hasAnswered
                )
                ForEach(coordinator.rivals) { rival in
                    chip(
                        name: rival.name,
                        score: rival.score,
                        hasAnswered: rival.hasScored(round: coordinator.questionIndex)
                    )
                }
            }
        }
        .padding(.top, DesignSystem.Spacing.xs)
    }

    func chip(name: String, score: Int, hasAnswered: Bool) -> some View {
        let status = MatchRivalStatus.answering(hasAnswered: hasAnswered)
        return MatchOpponentChip(name: name, score: "\(score)", status: status.text, systemImage: status.systemImage)
    }

    var progressBar: some View {
        SessionProgressBar(
            progress: Double(coordinator.questionIndex + (hasAnswered ? 1 : 0))
                / Double(max(coordinator.questions.count, 1))
        )
        .padding(.horizontal, DesignSystem.Spacing.md)
    }
}

// MARK: - Question
private extension LocalMultiplayerMatchScreen {
    @ViewBuilder
    var questionContent: some View {
        if let question = currentQuestion {
            QuizQuestionView(
                question: question,
                quizType: coordinator.activeQuizType,
                selectedOptionID: selectedOptionID,
                correctOptionID: question.correctOptionID,
                showFeedback: selectedOptionID != nil,
                showFlagPreview: $showFlagPreview,
                onSelectOption: selectOption
            )
            .id(question.id)
            .transition(.opacity)
        } else {
            Spacer()
        }
    }
}

// MARK: - Helpers
private extension LocalMultiplayerMatchScreen {
    var currentQuestion: QuizQuestion? {
        coordinator.questions.indices.contains(coordinator.questionIndex)
            ? coordinator.questions[coordinator.questionIndex]
            : nil
    }

    /// Answered, or out of time.
    var hasAnswered: Bool {
        coordinator.ownRounds[coordinator.questionIndex] != nil
    }
}

// MARK: - Actions
private extension LocalMultiplayerMatchScreen {
    func selectOption(_ optionID: UUID) {
        guard selectedOptionID == nil, let question = currentQuestion else { return }
        selectedOptionID = optionID
        let isCorrect = optionID == question.correctOptionID
        checkedAnswer = AnswerFeedback(soundService: soundService).play(
            isCorrect: isCorrect,
            announcement: isCorrect ? nil : AnswerFeedback.incorrectAnnouncement(answer: answerText(for: question))
        )
        countInReviews(question: question, isCorrect: isCorrect)
        coordinator.submitAnswer(optionID: optionID)
    }

    func countInReviews(question: QuizQuestion, isCorrect: Bool) {
        guard let cardType = FlashcardType(quizType: coordinator.activeQuizType) else { return }
        flashcardService.recordGameAnswer(
            countryCode: question.correctCountry.code,
            type: cardType,
            isCorrect: isCorrect
        )
    }

    func answerText(for question: QuizQuestion) -> String {
        question.options.first { $0.id == question.correctOptionID }?.text ?? question.correctCountry.name
    }
}
#endif
