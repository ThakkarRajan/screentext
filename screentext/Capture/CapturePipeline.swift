import CoreGraphics
import Foundation

/// Runs screen capture and OCR off the main actor so the menu bar app stays responsive.
enum CapturePipeline {
    static func extractText(from rect: CGRect, languages: [String]) async throws -> String {
        try Task.checkCancellation()
        return try await Task(priority: .userInitiated) {
            try Task.checkCancellation()
            let image = try await ScreenCaptureManager().captureRegion(rect)
            try Task.checkCancellation()
            return try await TextRecognitionService().recognizeText(in: image, languages: languages)
        }.value
    }
}
