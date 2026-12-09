import Combine
import LinguaQuestCore

@MainActor
final class WordDetailsViewModel: ObservableObject {
    enum State: Equatable {
        case idle
        case loading
        case loaded([WordDefinition])
        case empty
        case failed(String)
    }

    let word: String

    @Published private(set) var state: State = .idle

    private let service: any DictionaryService

    init(
        word: String,
        service: any DictionaryService
    ) {
        self.word = word
        self.service = service
    }

    func load() async {
        guard state != .loading else {
            return
        }

        state = .loading

        do {
            let definitions = try await service.lookup(
                word: word
            )

            try Task.checkCancellation()

            if definitions.isEmpty {
                state = .empty
            } else {
                state = .loaded(definitions)
            }
        } catch is CancellationError {
            state = .idle
        } catch let error as DictionaryServiceError {
            state = .failed(message(for: error))
        } catch {
            state = .failed(
                "Не вдалося завантажити визначення. " +
                "Спробуй ще раз."
            )
        }
    }

    private func message(
        for error: DictionaryServiceError
    ) -> String {
        switch error {
        case .transport:
            return
                "Не вдалося з’єднатися зі словником. " +
                "Перевір інтернет і спробуй ще раз."

        case .invalidResponse:
            return
                "Словник повернув неочікувану відповідь. " +
                "Спробуй ще раз."

        case .httpStatus(let status):
            if status == 404 {
                return
                    "Словник не знайшов цього слова. " +
                    "Можна повторити запит пізніше."
            }

            return
                "Словник тимчасово недоступний. " +
                "Спробуй ще раз."

        case .decoding:
            return
                "Не вдалося прочитати дані словника. " +
                "Спробуй ще раз."
        }
    }
}
