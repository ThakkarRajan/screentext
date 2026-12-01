import XCTest
@testable import ScreenText

final class MainWindowSectionTests: XCTestCase {
    func testSettingsSectionMetadata() {
        let section = MainWindowSection.settings
        XCTAssertEqual(section.title, "Settings")
        XCTAssertEqual(section.systemImage, "gearshape")
        XCTAssertEqual(section.id, section)
    }

    func testAllCasesAreUnique() {
        let ids = MainWindowSection.allCases.map(\.id)
        XCTAssertEqual(Set(ids).count, MainWindowSection.allCases.count)
    }
}