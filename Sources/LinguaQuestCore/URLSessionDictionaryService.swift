import Foundation

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public actor URLSessionDictionaryService: DictionaryService {
    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func lookup(
        word: String
    ) async throws -> [WordDefinition] {
        guard let baseURL = URL(
            string: "https://api.dictionaryapi.dev/api/v2/entries/en/"
        ) else {
            throw DictionaryServiceError.invalidResponse
        }

        let url = baseURL.appendingPathComponent(
            word.lowercased()
        )

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 15
        request.setValue(
            "application/json",
            forHTTPHeaderField: "Accept"
        )

        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await session.data(
                for: request
            )
        } catch {
            if error is CancellationError
                || Task.isCancelled
                || (error as? URLError)?.code == .cancelled
            {
                throw CancellationError()
            }

            throw DictionaryServiceError.transport
        }

        try Task.checkCancellation()

        guard let httpResponse = response as? HTTPURLResponse else {
            throw DictionaryServiceError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            throw DictionaryServiceError.httpStatus(
                httpResponse.statusCode
            )
        }

        if httpResponse.statusCode == 204 {
            return []
        }

        let entries: [DictionaryEntryDTO]

        do {
            entries = try JSONDecoder().decode(
                [DictionaryEntryDTO].self,
                from: data
            )
        } catch {
            throw DictionaryServiceError.decoding
        }

        return makeDefinitions(from: entries)
    }

    private func makeDefinitions(
        from entries: [DictionaryEntryDTO]
    ) -> [WordDefinition] {
        var result: [WordDefinition] = []

        for entry in entries {
            let phonetic =
                entry.phonetic
                ?? entry.phonetics?
                    .compactMap { $0.text }
                    .first

            for meaning in entry.meanings {
                for item in meaning.definitions {
                    let definition =
                        item.definition.trimmingCharacters(
                            in: .whitespacesAndNewlines
                        )

                    guard !definition.isEmpty else {
                        continue
                    }

                    result.append(
                        WordDefinition(
                            word: entry.word,
                            phonetic: phonetic,
                            partOfSpeech: meaning.partOfSpeech,
                            definition: definition
                        )
                    )
                }
            }
        }

        return result
    }
}