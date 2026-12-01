import CoreGraphics
import Foundation
@preconcurrency import Vision

enum OCRError: LocalizedError {
    case invalidImage
    case noResults
    case visionFailure(Error)

    var errorDescription: String? {
        switch self {
        case .invalidImage:
            return "The captured image could not be processed."
        case .noResults:
            return "No text was recognized in the selection."
        case .visionFailure(let error):
            return error.localizedDescription
        }
    }
}

/// ScreenCaptureKit IOSurface images can make Vision throw `CRImageReaderError`; flatten to sRGB first.
enum VisionOCRImageNormalizer {
    static func normalizeForVision(_ image: CGImage) -> CGImage {
        let width = image.width
        let height = image.height
        guard width > 0, height > 0 else { return image }

        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)
            ?? image.colorSpace
            ?? CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue

        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else {
            return image
        }

        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage() ?? image
    }
}

struct TextRecognitionService {
    func recognizeText(in image: CGImage, languages: [String]) async throws -> String {
        let image = VisionOCRImageNormalizer.normalizeForVision(image)
        guard image.width >= 1, image.height >= 1 else {
            throw OCRError.invalidImage
        }

        if #available(macOS 15.0, *) {
            return try await recognizeTextModern(in: image, languages: languages)
        }

        guard try await containsTextRegions(in: image) else {
            throw OCRError.noResults
        }
        return try await performAccurateRecognition(in: image, languages: languages)
    }

    @available(macOS 15.0, *)
    private func recognizeTextModern(in image: CGImage, languages: [String]) async throws -> String {
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.minimumTextHeightFraction = 0.01
        let langs = languages.isEmpty ? ["en-US"] : languages
        request.recognitionLanguages = langs.map { Locale.Language(identifier: $0) }

        do {
            let observations = try await request.perform(on: image)
            let result = Self.joinedText(from: observations)
            if result.isEmpty { throw OCRError.noResults }
            return result
        } catch let error as OCRError {
            throw error
        } catch {
            throw OCRError.visionFailure(error)
        }
    }

    /// Cheap Vision pass so empty selections fail fast instead of waiting on `.accurate` OCR.
    private func containsTextRegions(in image: CGImage) async throws -> Bool {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Bool, Error>) in
            let safe = SafeContinuation(continuation)
            let request = VNDetectTextRectanglesRequest { request, error in
                if let error {
                    safe.resume(throwing: OCRError.visionFailure(error))
                    return
                }
                let observations = request.results as? [VNTextObservation] ?? []
                safe.resume(returning: !observations.isEmpty)
            }

            DispatchQueue.global(qos: .userInitiated).async {
                let handler = VNImageRequestHandler(cgImage: image, options: [:])
                do {
                    try handler.perform([request])
                } catch {
                    safe.resume(throwing: OCRError.visionFailure(error))
                }
            }
        }
    }

    private func performAccurateRecognition(in image: CGImage, languages: [String]) async throws -> String {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<String, Error>) in
            let safe = SafeContinuation(continuation)

            let request = VNRecognizeTextRequest { request, error in
                if let error {
                    safe.resume(throwing: OCRError.visionFailure(error))
                    return
                }

                guard let observations = request.results as? [VNRecognizedTextObservation], !observations.isEmpty else {
                    safe.resume(throwing: OCRError.noResults)
                    return
                }

                let result = Self.joinedText(from: observations)
                if result.isEmpty {
                    safe.resume(throwing: OCRError.noResults)
                } else {
                    safe.resume(returning: result)
                }
            }

            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.revision = VNRecognizeTextRequestRevision2
            let langs = languages.isEmpty ? ["en-US"] : languages
            request.recognitionLanguages = langs
            request.minimumTextHeight = 0.01

            DispatchQueue.global(qos: .userInitiated).async {
                let handler = VNImageRequestHandler(cgImage: image, options: [:])
                do {
                    try handler.perform([request])
                } catch {
                    safe.resume(throwing: OCRError.visionFailure(error))
                }
            }
        }
    }

    private static func joinedText(from observations: [VNRecognizedTextObservation]) -> String {
        joinedLines(observations.map { observation in
            let candidate = observation.topCandidates(1).first?.string
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return (observation.boundingBox, candidate)
        })
    }

    @available(macOS 15.0, *)
    private static func joinedText(from observations: [RecognizedTextObservation]) -> String {
        joinedLines(observations.map { observation in
            let candidate = observation.topCandidates(1).first?.string
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return (boundingBox(for: observation), candidate)
        })
    }

    @available(macOS 15.0, *)
    private static func boundingBox(for observation: RecognizedTextObservation) -> CGRect {
        let corners = [observation.topLeft, observation.topRight, observation.bottomRight, observation.bottomLeft]
        let xs = corners.map(\.x)
        let ys = corners.map(\.y)
        let minX = xs.min() ?? 0
        let minY = ys.min() ?? 0
        let maxX = xs.max() ?? minX
        let maxY = ys.max() ?? minY
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    private static func joinedLines(_ items: [(CGRect, String)]) -> String {
        let sorted = items.sorted { lhs, rhs in
            let yDelta = lhs.0.midY - rhs.0.midY
            if abs(yDelta) > 0.015 {
                return yDelta > 0
            }
            return lhs.0.minX < rhs.0.minX
        }

        var lines: [String] = []
        var previousMidY: CGFloat?

        for (box, text) in sorted {
            guard !text.isEmpty else { continue }

            if let previousMidY, abs(box.midY - previousMidY) > 0.02 {
                lines.append("")
            }
            lines.append(text)
            previousMidY = box.midY
        }

        return lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

typealias OCRManager = TextRecognitionService