import SwiftUI
import LinguaQuestCore

@MainActor
struct WordDetailsView: View {
    @StateObject private var viewModel: WordDetailsViewModel

    @State private var requestID = 0

    init(
        word: String,
        service: any DictionaryService
    ) {
        _viewModel = StateObject(
            wrappedValue: WordDetailsViewModel(
                word: word,
                service: service
            )
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(viewModel.word)
                    .font(.largeTitle)
                    .bold()

                Text("Визначення англійською")
                    .foregroundStyle(.secondary)

                stateContent
            }
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .padding()
        }
        .navigationTitle("Про слово")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: requestID) {
            await viewModel.load()
        }
    }

    @ViewBuilder
    private var stateContent: some View {
        switch viewModel.state {
        case .idle:
            Text("Готуємо словникову картку…")
                .foregroundStyle(.secondary)

        case .loading:
            ProgressView("Завантажуємо визначення…")
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)

        case .loaded(let definitions):
            VStack(alignment: .leading, spacing: 16) {
                ForEach(
                    definitions.indices,
                    id: \.self
                ) { index in
                    definitionCard(
                        definitions[index]
                    )
                }
            }

        case .empty:
            VStack(alignment: .leading, spacing: 12) {
                Text("Визначень поки немає")
                    .font(.headline)

                Text(
                    "Словник не повернув визначень " +
                    "для цього слова."
                )
                .foregroundStyle(.secondary)

                retryButton
            }

        case .failed(let message):
            VStack(alignment: .leading, spacing: 12) {
                Text("Не вдалося завантажити")
                    .font(.headline)

                Text(message)
                    .foregroundStyle(.secondary)

                retryButton
            }
        }
    }

    private var retryButton: some View {
        Button("Повторити") {
            requestID += 1
        }
        .buttonStyle(.borderedProminent)
    }

    private func definitionCard(
        _ item: WordDefinition
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if let phonetic = item.phonetic,
               !phonetic.isEmpty {
                Text(phonetic)
                    .foregroundStyle(.secondary)
            }

            Text(item.partOfSpeech)
                .font(.subheadline)
                .italic()

            Text(item.definition)
                .font(.body)
        }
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
    }
}

#Preview("Словникова картка") {
    NavigationStack {
        WordDetailsView(
            word: "apple",
            service: DemoDictionaryService()
        )
    }
}
