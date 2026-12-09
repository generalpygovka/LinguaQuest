struct DictionaryEntryDTO: Decodable {
    let word: String
    let phonetic: String?
    let phonetics: [DictionaryPhoneticDTO]?
    let meanings: [DictionaryMeaningDTO]
}

struct DictionaryPhoneticDTO: Decodable {
    let text: String?
}

struct DictionaryMeaningDTO: Decodable {
    let partOfSpeech: String
    let definitions: [DictionaryDefinitionDTO]
}

struct DictionaryDefinitionDTO: Decodable {
    let definition: String
}