import AppKit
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

final class MainWindowLaunchPolicyTests: XCTestCase {
    func testUserLaunchShowsWindow() {
        let policy = MainWindowLaunchPolicy(
            eventID: kAEOpenApplication,
            propData: nil,
            restoreState: nil,
            isDefaultLaunch: true,
            parentExecutable: "/System/Library/CoreServices/Finder.app/Contents/MacOS/Finder"
        )
        XCTAssertFalse(policy.suppressMainWindow)
    }

    func testLoginItemSuppressesWindow() {
        let policy = MainWindowLaunchPolicy(
            eventID: kAEOpenApplication,
            propData: keyAELaunchedAsLogInItem,
            restoreState: nil,
            isDefaultLaunch: false,
            parentExecutable: "/sbin/launchd"
        )
        XCTAssertTrue(policy.suppressMainWindow)
    }

    func testServiceItemSuppressesWindow() {
        let policy = MainWindowLaunchPolicy(
            eventID: kAEOpenApplication,
            propData: keyAELaunchedAsServiceItem,
            restoreState: nil,
            isDefaultLaunch: true,
            parentExecutable: "/sbin/launchd"
        )
        XCTAssertTrue(policy.suppressMainWindow)
    }

    func testSessionResumeSuppressesWindow() {
        let policy = MainWindowLaunchPolicy(
            eventID: kAEOpenApplication,
            propData: nil,
            restoreState: kAEYes,
            isDefaultLaunch: false,
            parentExecutable: "/sbin/launchd"
        )
        XCTAssertTrue(policy.suppressMainWindow)
    }

    func testLoginWindowParentSuppressesWindow() {
        XCTAssertTrue(MainWindowLaunchPolicy.isLoginWindow("/System/Library/CoreServices/loginwindow"))
        let policy = MainWindowLaunchPolicy(
            eventID: kAEOpenApplication,
            propData: nil,
            restoreState: nil,
            isDefaultLaunch: true,
            parentExecutable: "/System/Library/CoreServices/loginwindow"
        )
        XCTAssertTrue(policy.suppressMainWindow)
    }

    func testDefaultLaunchWithRestoreStillShowsWindow() {
        let policy = MainWindowLaunchPolicy(
            eventID: kAEOpenApplication,
            propData: nil,
            restoreState: kAEYes,
            isDefaultLaunch: true,
            parentExecutable: "/System/Library/CoreServices/Finder.app/Contents/MacOS/Finder"
        )
        XCTAssertFalse(policy.suppressMainWindow)
    }
}