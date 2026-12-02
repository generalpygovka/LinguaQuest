import XCTest
import Foundation
import Combine
import LinguaQuestCore
@testable import LinguaQuest

final class WordDetailsViewModelTests: XCTestCase {
    @MainActor
    func testSuccessPublishesLoadingAndDefinitions() async {
        let definitions = [makeDefinition()]

        let service = ScriptedDictionaryService(
            responses: [
                .success(definitions)
            ]
        )

        let viewModel = WordDetailsViewModel(
            word: "apple",
            service: service
        )

        var receivedStates: [WordDetailsViewModel.State] = []

        let subscription = viewModel.$state.sink { state in
            receivedStates.append(state)
        }

        defer {
            subscription.cancel()
        }

        XCTAssertEqual(viewModel.state, .idle)

        await viewModel.load()

        XCTAssertEqual(
            receivedStates,
            [
                .idle,
                .loading,
                .loaded(definitions)
            ]
        )

        let requestedWords = await service.receivedWords()

        XCTAssertEqual(
            requestedWords,
            ["apple"]
        )
    }

    @MainActor
    func testEmptyResponseShowsEmptyState() async {
        let service = ScriptedDictionaryService(
            responses: [
                .success([])
            ]
        )

        let viewModel = WordDetailsViewModel(
            word: "apple",
            service: service
        )

        await viewModel.load()

        XCTAssertEqual(viewModel.state, .empty)
    }

    @MainActor
    func testTransportFailureShowsConnectionMessage() async {
        let service = ScriptedDictionaryService(
            responses: [
                .failure(.transport)
            ]
        )

        let viewModel = WordDetailsViewModel(
            word: "apple",
            service: service
        )

        await viewModel.load()

        XCTAssertEqual(
            viewModel.state,
            .failed(
                "Не вдалося з’єднатися зі словником. " +
                "Перевір інтернет і спробуй ще раз."
            )
        )
    }

    @MainActor
    func testHTTPNotFoundRemainsAnError() async {
        let service = ScriptedDictionaryService(
            responses: [
                .failure(.httpStatus(404))
            ]
        )

        let viewModel = WordDetailsViewModel(
            word: "unknown",
            service: service
        )

        await viewModel.load()

        XCTAssertEqual(
            viewModel.state,
            .failed(
                "Словник не знайшов цього слова. " +
                "Можна повторити запит пізніше."
            )
        )

        XCTAssertNotEqual(viewModel.state, .empty)
    }

    @MainActor
    func testHTTPServerFailureShowsServerMessage() async {
        let service = ScriptedDictionaryService(
            responses: [
                .failure(.httpStatus(500))
            ]
        )

        let viewModel = WordDetailsViewModel(
            word: "apple",
            service: service
        )

        await viewModel.load()

        XCTAssertEqual(
            viewModel.state,
            .failed(
                "Словник тимчасово недоступний. " +
                "Спробуй ще раз."
            )
        )
    }

    @MainActor
    func testDecodingFailureShowsDataMessage() async {
        let service = ScriptedDictionaryService(
            responses: [
                .failure(.decoding)
            ]
        )

        let viewModel = WordDetailsViewModel(
            word: "apple",
            service: service
        )

        await viewModel.load()

        XCTAssertEqual(
            viewModel.state,
            .failed(
                "Не вдалося прочитати дані словника. " +
                "Спробуй ще раз."
            )
        )
    }

    @MainActor
    func testRetryAfterFailureLoadsDefinitions() async {
        let definitions = [makeDefinition()]

        let service = ScriptedDictionaryService(
            responses: [
                .failure(.transport),
                .success(definitions)
            ]
        )

        let viewModel = WordDetailsViewModel(
            word: "apple",
            service: service
        )

        await viewModel.load()

        guard case .failed = viewModel.state else {
            XCTFail("Перший запит мав завершитися помилкою.")
            return
        }

        await viewModel.load()

        XCTAssertEqual(
            viewModel.state,
            .loaded(definitions)
        )

        let requestedWords = await service.receivedWords()

        XCTAssertEqual(
            requestedWords,
            ["apple", "apple"]
        )
    }

    @MainActor
    func testCancellationDoesNotShowFailure() async {
        let service = ScriptedDictionaryService(
            responses: [
                .cancelled
            ]
        )

        let viewModel = WordDetailsViewModel(
            word: "apple",
            service: service
        )

        await viewModel.load()

        XCTAssertEqual(viewModel.state, .idle)
    }

    private func makeDefinition() -> WordDefinition {
        return WordDefinition(
            word: "apple",
            phonetic: nil,
            partOfSpeech: "noun",
            definition: "A round fruit that grows on a tree."
        )
    }
}

private actor ScriptedDictionaryService: DictionaryService {
    enum Response: Sendable {
        case success([WordDefinition])
        case failure(DictionaryServiceError)
        case cancelled
    }

    private var responses: [Response]
    private var requestedWords: [String] = []

    init(responses: [Response]) {
        self.responses = responses
    }

    func lookup(
        word: String
    ) async throws -> [WordDefinition] {
        requestedWords.append(word)

        guard !responses.isEmpty else {
            throw ScriptedServiceError.unexpectedRequest
        }

        let response = responses.removeFirst()

        switch response {
        case .success(let definitions):
            return definitions

        case .failure(let error):
            throw error

        case .cancelled:
            throw CancellationError()
        }
    }

    func receivedWords() -> [String] {
        return requestedWords
    }
}

private enum ScriptedServiceError: Error {
    case unexpectedRequest
}
