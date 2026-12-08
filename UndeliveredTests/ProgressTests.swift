import XCTest
@testable import Undelivered

final class ProgressTests: XCTestCase {
    private var fileURL: URL!

    override func setUp() {
        super.setUp()
        fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("progress.json")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent())
        super.tearDown()
    }

    func testProgressSurvivesARelaunch() {
        let store = ProgressStore(fileURL: fileURL)
        store.markPrologueSeen()
        store.deliver("c1-01")
        let run = SavedRun(letterID: "c1-06", order: ["A"], solved: [], stamps: 3, mistakes: 1, tried: [["A", "B", "C", "D"]])
        store.save(run)

        let reopened = ProgressStore(fileURL: fileURL)
        XCTAssertTrue(reopened.data.seenPrologue)
        XCTAssertTrue(reopened.isDelivered("c1-01"))
        XCTAssertEqual(reopened.savedRun(for: "c1-06"), run)
        XCTAssertNil(reopened.savedRun(for: "c1-01"))
    }

    func testDeliveringClearsThatLettersRun() {
        let store = ProgressStore(fileURL: nil)
        store.save(SavedRun(letterID: "c1-06", order: [], solved: [], stamps: 4, mistakes: 0, tried: []))
        store.deliver("c1-06")
        store.deliver("c1-06")
        XCTAssertNil(store.data.run)
        XCTAssertEqual(store.data.delivered, ["c1-06"], "delivered once")
    }

    func testOlderFilesStillLoad() throws {
        let decoded = try JSONDecoder().decode(ProgressData.self, from: Data("{}".utf8))
        XCTAssertEqual(decoded, ProgressData())
    }

    func testNextLetterSkipsDeliveredOnes() {
        let pack = LetterPack.load()
        guard pack.letters.count >= 2 else { return XCTFail("pack needs two letters") }
        let store = ProgressStore(fileURL: nil)
        XCTAssertEqual(store.next(in: pack)?.id, pack.letters[0].id)
        store.deliver(pack.letters[0].id)
        XCTAssertEqual(store.next(in: pack)?.id, pack.letters[1].id)
        for letter in pack.letters { store.deliver(letter.id) }
        XCTAssertNil(store.next(in: pack))
    }
}
