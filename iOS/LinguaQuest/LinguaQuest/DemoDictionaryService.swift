import Foundation
import LinguaQuestCore

struct DemoDictionaryService: DictionaryService {
    enum Scenario: Sendable {
        case success
        case empty
        case failure(DictionaryServiceError)
    }

    let scenario: Scenario

    init(scenario: Scenario = .success) {
        self.scenario = scenario
    }

    func lookup(
        word: String
    ) async throws -> [WordDefinition] {
        try await Task.sleep(
            nanoseconds: 700_000_000
        )

        switch scenario {
        case .success:
            return [
                WordDefinition(
                    word: word,
                    phonetic: "/ˈæp.əl/",
                    partOfSpeech: "noun",
                    definition:
                        "A round fruit that grows on a tree."
                )
            ]

        case .empty:
            return []

        case .failure(let error):
            throw error
        }
    }
}
