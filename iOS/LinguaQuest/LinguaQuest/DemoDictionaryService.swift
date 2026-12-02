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
            return definitions(for: word)

        case .empty:
            return []

        case .failure(let error):
            throw error
        }
    }

    private func definitions(
        for word: String
    ) -> [WordDefinition] {
        let definition: String

        switch word.lowercased() {
        case "apple":
            definition =
                "A round fruit that grows on a tree."

        case "book":
            definition =
                "A set of pages with text or pictures."

        case "sun":
            definition =
                "The star that gives Earth light and heat."

        case "airport":
            definition =
                "A place where planes take off and land."

        case "ticket":
            definition =
                "A document that lets you travel or enter a place."

        case "hotel":
            definition =
                "A building where people pay to stay."

        default:
            return []
        }

        return [
            WordDefinition(
                word: word,
                phonetic: nil,
                partOfSpeech: "noun",
                definition: definition
            )
        ]
    }
}
