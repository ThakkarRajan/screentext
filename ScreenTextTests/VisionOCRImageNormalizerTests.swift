import CoreGraphics
import XCTest
@testable import ScreenText

final class VisionOCRImageNormalizerTests: XCTestCase {
    func testNormalizePreservesDimensions() {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
        guard let context = CGContext(
            data: nil,
            width: 24,
            height: 16,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ), let source = context.makeImage() else {
            XCTFail("Could not create test image")
            return
        }

        let normalized = VisionOCRImageNormalizer.normalizeForVision(source)
        XCTAssertEqual(normalized.width, 24)
        XCTAssertEqual(normalized.height, 16)
        XCTAssertNotNil(normalized.colorSpace)
    }
}