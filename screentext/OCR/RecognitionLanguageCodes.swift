import Foundation

/// Parses and formats OCR language codes stored in UserDefaults / Settings.
enum RecognitionLanguageCodes {
    static func parse(_ value: String) -> [String] {
        value.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    static func storageString(for codes: [String]) -> String {
        codes.joined(separator: ",")
    }

    static func displayString(for codes: [String]) -> String {
        codes.joined(separator: ", ")
    }
}