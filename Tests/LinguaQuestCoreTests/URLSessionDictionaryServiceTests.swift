import XCTest
import Foundation

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

@testable import LinguaQuestCore

final class URLSessionDictionaryServiceTests: XCTestCase {
    func testDecodesDefinitionsAndBuildsGETRequest() async throws {
        let result = try await lookup(
            using: SuccessfulDictionaryProtocol.self,
            word: "APPLE"
        )

        XCTAssertEqual(
            result,
            [
                WordDefinition(
                    word: "apple",
                    phonetic: "/ˈæp.əl/",
                    partOfSpeech: "noun",
                    definition: "A fruit."
                ),
                WordDefinition(
                    word: "apple",
                    phonetic: "/ˈæp.əl/",
                    partOfSpeech: "noun",
                    definition: "A tree."
                )
            ]
        )
    }

    func testUsesPhoneticsWhenMainPhoneticIsMissing() async throws {
        let result = try await lookup(
            using: PhoneticsDictionaryProtocol.self,
            word: "book"
        )

        XCTAssertEqual(
            result,
            [
                WordDefinition(
                    word: "book",
                    phonetic: "/bʊk/",
                    partOfSpeech: "noun",
                    definition: "A set of pages."
                )
            ]
        )
    }

    func testEmptyArrayReturnsNoDefinitions() async throws {
        let result = try await lookup(
            using: DictionaryURLProtocolStub.self
        )

        XCTAssertTrue(result.isEmpty)
    }

    func testHTTP204ReturnsNoDefinitions() async throws {
        let result = try await lookup(
            using: NoContentDictionaryProtocol.self
        )

        XCTAssertTrue(result.isEmpty)
    }

    func testHTTPStatusIsCheckedBeforeDecoding() async {
        await assertServiceError(
            .httpStatus(500),
            using: ServerFailureDictionaryProtocol.self
        )
    }

    func testHTTP404RemainsAnError() async {
        await assertServiceError(
            .httpStatus(404),
            using: NotFoundDictionaryProtocol.self
        )
    }

    func testMalformedJSONProducesDecodingError() async {
        await assertServiceError(
            .decoding,
            using: MalformedDictionaryProtocol.self
        )
    }

    func testMissingRequiredFieldProducesDecodingError() async {
        await assertServiceError(
            .decoding,
            using: MissingFieldDictionaryProtocol.self
        )
    }

    func testConnectionFailureProducesTransportError() async {
        await assertServiceError(
            .transport,
            using: OfflineDictionaryProtocol.self
        )
    }

    private func lookup(
        using protocolType: URLProtocol.Type,
        word: String = "apple"
    ) async throws -> [WordDefinition] {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [protocolType]

        let session = URLSession(
            configuration: configuration
        )

        defer {
            session.invalidateAndCancel()
        }

        let service = URLSessionDictionaryService(
            session: session
        )

        return try await service.lookup(word: word)
    }

    private func assertServiceError(
        _ expected: DictionaryServiceError,
        using protocolType: URLProtocol.Type,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async {
        do {
            _ = try await lookup(using: protocolType)

            XCTFail(
                "Очікувалася помилка сервісу.",
                file: file,
                line: line
            )
        } catch {
            XCTAssertEqual(
                error as? DictionaryServiceError,
                expected,
                file: file,
                line: line
            )
        }
    }
}

private class DictionaryURLProtocolStub:
    URLProtocol
{
    class var statusCode: Int {
        return 200
    }

    class var responseBody: String {
        return "[]"
    }

    class var connectionError: URLError? {
        return nil
    }

    override class func canInit(
        with request: URLRequest
    ) -> Bool {
        return true
    }

    override class func canonicalRequest(
        for request: URLRequest
    ) -> URLRequest {
        return request
    }

    override func startLoading() {
        if let error = type(of: self).connectionError {
            client?.urlProtocol(
                self,
                didFailWithError: error
            )
            return
        }

        guard let url = request.url,
              let response = HTTPURLResponse(
                url: url,
                statusCode: type(of: self).statusCode,
                httpVersion: "HTTP/1.1",
                headerFields: [
                    "Content-Type": "application/json"
                ]
              )
        else {
            client?.urlProtocol(
                self,
                didFailWithError: URLError(.badServerResponse)
            )
            return
        }

        client?.urlProtocol(
            self,
            didReceive: response,
            cacheStoragePolicy: .notAllowed
        )

        client?.urlProtocol(
            self,
            didLoad: Data(type(of: self).responseBody.utf8)
        )

        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

private final class SuccessfulDictionaryProtocol:
    DictionaryURLProtocolStub
{
    override class var responseBody: String {
        return """
        [
          {
            "word": "apple",
            "phonetic": "/ˈæp.əl/",
            "meanings": [
              {
                "partOfSpeech": "noun",
                "definitions": [
                  {
                    "definition": "A fruit."
                  },
                  {
                    "definition": "A tree."
                  }
                ]
              }
            ]
          }
        ]
        """
    }

    override func startLoading() {
        XCTAssertEqual(request.httpMethod, "GET")

        XCTAssertEqual(
            request.url?.absoluteString,
            "https://api.dictionaryapi.dev/api/v2/entries/en/apple"
        )

        XCTAssertEqual(
            request.value(forHTTPHeaderField: "Accept"),
            "application/json"
        )

        super.startLoading()
    }
}

private final class PhoneticsDictionaryProtocol:
    DictionaryURLProtocolStub
{
    override class var responseBody: String {
        return """
        [
          {
            "word": "book",
            "phonetics": [
              {
                "text": "/bʊk/"
              }
            ],
            "meanings": [
              {
                "partOfSpeech": "noun",
                "definitions": [
                  {
                    "definition": "A set of pages."
                  }
                ]
              }
            ]
          }
        ]
        """
    }
}

private final class NoContentDictionaryProtocol:
    DictionaryURLProtocolStub
{
    override class var statusCode: Int {
        return 204
    }

    override class var responseBody: String {
        return ""
    }
}

private final class ServerFailureDictionaryProtocol:
    DictionaryURLProtocolStub
{
    override class var statusCode: Int {
        return 500
    }

    override class var responseBody: String {
        return "This is not JSON."
    }
}

private final class NotFoundDictionaryProtocol:
    DictionaryURLProtocolStub
{
    override class var statusCode: Int {
        return 404
    }
}

private final class MalformedDictionaryProtocol:
    DictionaryURLProtocolStub
{
    override class var responseBody: String {
        return "{ broken JSON"
    }
}

private final class MissingFieldDictionaryProtocol:
    DictionaryURLProtocolStub
{
    override class var responseBody: String {
        return """
        [
          {
            "word": "apple"
          }
        ]
        """
    }
}

private final class OfflineDictionaryProtocol:
    DictionaryURLProtocolStub
{
    override class var connectionError: URLError? {
        return URLError(.notConnectedToInternet)
    }
}

#if canImport(Darwin)
extension DictionaryURLProtocolStub: @unchecked Sendable {}
extension SuccessfulDictionaryProtocol: @unchecked Sendable {}
extension PhoneticsDictionaryProtocol: @unchecked Sendable {}
extension NoContentDictionaryProtocol: @unchecked Sendable {}
extension ServerFailureDictionaryProtocol: @unchecked Sendable {}
extension NotFoundDictionaryProtocol: @unchecked Sendable {}
extension MalformedDictionaryProtocol: @unchecked Sendable {}
extension MissingFieldDictionaryProtocol: @unchecked Sendable {}
extension OfflineDictionaryProtocol: @unchecked Sendable {}
#endif