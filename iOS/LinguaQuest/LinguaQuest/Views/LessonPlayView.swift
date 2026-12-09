import SwiftUI
import LinguaQuestCore

@MainActor
struct LessonPlayView: View {
    @ObservedObject var viewModel: LessonViewModel

    let onCompleted: () -> Void
    let onOpenWord: (String) -> Void

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("LinguaQuest")
                    .font(.largeTitle)
                    .bold()

                Text(viewModel.lessonTitle)
                    .font(.title2)

                Text("Бали: \(viewModel.score)")
                    .font(.headline)

                if let question = viewModel.currentQuestion {
                    questionView(for: question)
                } else if viewModel.isCompleted {
                    Text("Урок завершено.")
                } else {
                    Text("Не вдалося отримати запитання.")
                }
            }
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .padding()
        }
    }

    private func questionView(
        for question: Question
    ) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(
                "Запитання \(viewModel.questionNumber) " +
                "із \(viewModel.questionCount)"
            )
            .foregroundStyle(.secondary)

            Text("Як перекладається слово?")
                .font(.headline)

            Text(question.word)
                .font(.largeTitle)
                .bold()

            ForEach(
                question.options.indices,
                id: \.self
            ) { index in
                Button {
                    viewModel.submitAnswer(at: index)
                } label: {
                    Text(question.options[index])
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.questionFinished)
            }

            Button("Підказка") {
                withAnimation(
                    reduceMotion
                        ? nil
                        : .easeInOut(duration: 0.25)
                ) {
                    viewModel.showHint()
                }
            }
            .buttonStyle(.bordered)
            .disabled(viewModel.questionFinished)

            if let hintText = viewModel.hintText {
                Text(hintText)
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )
                    .padding()
                    .background(
                        Color.blue.opacity(0.08),
                        in: RoundedRectangle(
                            cornerRadius: 12
                        )
                    )
                    .transition(
                        .opacity.combined(
                            with: .move(edge: .top)
                        )
                    )
            }

            if !viewModel.message.isEmpty {
                Text(viewModel.message)
                    .font(.headline)
            }

            if viewModel.questionFinished {
                Button("Про слово") {
                    onOpenWord(question.word)
                }
                .buttonStyle(.bordered)

                Button(viewModel.nextButtonTitle) {
                    viewModel.nextQuestion()

                    if viewModel.isCompleted {
                        onCompleted()
                    }
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }
}
