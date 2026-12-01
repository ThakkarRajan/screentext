import XCTest
@testable import ScreenText

final class CaptureBusyMessagingTests: XCTestCase {
    func testRecognizingBodyMentionsCancel() {
        let body = CaptureBusyMessaging.notificationBody(for: .recognizingText)
        XCTAssertNotNil(body)
        XCTAssertTrue(body?.contains("Cancel") == true)
    }

    func testIdleHasNoNotificationBody() {
        XCTAssertNil(CaptureBusyMessaging.notificationBody(for: .idle))
    }
}