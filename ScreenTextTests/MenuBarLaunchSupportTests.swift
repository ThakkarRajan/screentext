import XCTest
@testable import ScreenText

final class MenuBarLaunchSupportTests: XCTestCase {
    func testRegularWhenTitledWindowVisible() {
        XCTAssertEqual(
            MenuBarLaunchSupport.preferredActivationPolicy(
                hasVisibleTitledWindow: true,
                menuBarItemHiddenBySystem: false
            ),
            .regular
        )
    }

    func testAccessoryWhenNoWindowAndMenuBarVisible() {
        XCTAssertEqual(
            MenuBarLaunchSupport.preferredActivationPolicy(
                hasVisibleTitledWindow: false,
                menuBarItemHiddenBySystem: false
            ),
            .accessory
        )
    }

    func testRegularWhenMenuBarItemHidden() {
        XCTAssertEqual(
            MenuBarLaunchSupport.preferredActivationPolicy(
                hasVisibleTitledWindow: false,
                menuBarItemHiddenBySystem: true
            ),
            .regular
        )
    }
}