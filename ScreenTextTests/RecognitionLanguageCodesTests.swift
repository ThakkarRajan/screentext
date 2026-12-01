import XCTest
@testable import ScreenText

final class RecognitionLanguageCodesTests: XCTestCase {
    func testParseSingleCode() {
        XCTAssertEqual(RecognitionLanguageCodes.parse("en-US"), ["en-US"])
    }

    func testParseTrimsWhitespaceAroundCommas() {
        XCTAssertEqual(
            RecognitionLanguageCodes.parse("en-US, fr-FR ,  de-DE"),
            ["en-US", "fr-FR", "de-DE"]
        )
    }

    func testParseEmptyAndTrailingComma() {
        XCTAssertTrue(RecognitionLanguageCodes.parse("").isEmpty)
        XCTAssertTrue(RecognitionLanguageCodes.parse("   ").isEmpty)
        XCTAssertEqual(RecognitionLanguageCodes.parse("en-US,"), ["en-US"])
    }

    func testStorageAndDisplayRoundTrip() {
        let codes = ["en-US", "fr-FR"]
        XCTAssertEqual(
            RecognitionLanguageCodes.parse(RecognitionLanguageCodes.storageString(for: codes)),
            codes
        )
        XCTAssertEqual(RecognitionLanguageCodes.displayString(for: codes), "en-US, fr-FR")
    }
}