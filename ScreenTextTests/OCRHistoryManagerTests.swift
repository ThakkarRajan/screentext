import XCTest
@testable import ScreenText

@MainActor
final class OCRHistoryManagerTests: XCTestCase {
    private var tempFolder: URL!

    override func setUpWithError() throws {
        tempFolder = FileManager.default.temporaryDirectory
            .appendingPathComponent("ScreenTextTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempFolder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tempFolder)
        tempFolder = nil
    }

    private func historyURL() -> URL {
        tempFolder.appendingPathComponent("history.json")
    }

    private func waitForHistoryFile(at url: URL, file: StaticString = #file, line: UInt = #line) {
        let deadline = Date().addingTimeInterval(3)
        while Date() < deadline {
            if FileManager.default.fileExists(atPath: url.path),
               let data = try? Data(contentsOf: url),
               !data.isEmpty {
                return
            }
            Thread.sleep(forTimeInterval: 0.02)
        }
        XCTFail("history not persisted", file: file, line: line)
    }

    func testDeduplicatesIdenticalBackToBackText() {
        let manager = OCRHistoryManager(storageFileURL: historyURL())
        manager.add(text: "duplicate")
        manager.add(text: "duplicate")

        XCTAssertEqual(manager.entries.count, 1)
        XCTAssertEqual(manager.entries[0].text, "duplicate")
    }

    func testPersistsEntriesToDisk() {
        let url = historyURL()
        let manager = OCRHistoryManager(storageFileURL: url)
        manager.add(text: "persist me", source: .captured)
        waitForHistoryFile(at: url)

        let reloaded = OCRHistoryManager(storageFileURL: url)
        XCTAssertEqual(reloaded.entries.first?.text, "persist me")
        XCTAssertEqual(reloaded.entries.first?.source, .captured)
    }

    func testClearAllRemovesEntries() {
        let manager = OCRHistoryManager(storageFileURL: historyURL())
        manager.add(text: "one")
        manager.clearAll()
        XCTAssertTrue(manager.entries.isEmpty)
    }

    func testDifferentTextCreatesMultipleEntries() {
        let manager = OCRHistoryManager(storageFileURL: historyURL())
        manager.add(text: "first")
        manager.add(text: "second")
        XCTAssertEqual(manager.entries.count, 2)
        XCTAssertEqual(manager.entries[0].text, "second")
        XCTAssertEqual(manager.entries[1].text, "first")
    }

    func testDedupeSameTextBackToBackKeepsSingleEntry() {
        let manager = OCRHistoryManager(storageFileURL: historyURL())
        manager.add(text: "same", source: .captured)
        manager.add(text: "same", source: .copied)
        XCTAssertEqual(manager.entries.count, 1)
        XCTAssertEqual(manager.entries[0].source, .captured)
    }

    func testCapsHistoryAtTwoHundredEntries() {
        let manager = OCRHistoryManager(storageFileURL: historyURL())
        for i in 0..<205 {
            manager.add(text: "line-\(i)")
        }
        XCTAssertEqual(manager.entries.count, 200)
        XCTAssertEqual(manager.entries.first?.text, "line-204")
        XCTAssertEqual(manager.entries.last?.text, "line-5")
    }
}
