public struct WordDefinition: Equatable, Sendable {
    public let word: String
    public let phonetic: String?
    public let partOfSpeech: String
    public let definition: String

    public init(
        word: String,
        phonetic: String?,
        partOfSpeech: String,
        definition: String
    ) {
        self.word = word
        self.phonetic = phonetic
        self.partOfSpeech = partOfSpeech
        self.definition = definition
    }
}

public protocol DictionaryService: Sendable {
    func lookup(word: String) async throws -> [WordDefinition]
}

public enum DictionaryServiceError: Error, Equatable, Sendable {
    case transport
    case invalidResponse
    case httpStatus(Int)
    case decoding
}
