import XCTest
@testable import Undelivered

/// The bundled letters. pipeline/check_letters.py runs the same uniqueness rule on Linux.
final class LetterPackTests: XCTestCase {
    let pack = LetterPack.load()

    func testPackLoadsInPlayOrder() {
        XCTAssertFalse(pack.letters.isEmpty)
        XCTAssertEqual(Set(pack.letters.map(\.id)).count, pack.letters.count, "letter ids are unique")
        let keys = pack.letters.map { [$0.chapter, $0.number] }
        XCTAssertEqual(keys, keys.sorted { ($0[0], $0[1]) < ($1[0], $1[1]) })
    }

    func testEveryLetterIsAFourByFour() {
        for letter in pack.letters {
            XCTAssertEqual(letter.groups.count, 4, letter.id)
            XCTAssertEqual(Set(letter.cards).count, 16, "\(letter.id): 16 different cards")
            for group in letter.groups {
                XCTAssertEqual(group.cards.count, 4, "\(letter.id)/\(group.id)")
                XCTAssertTrue((1...4).contains(group.tier), "\(letter.id)/\(group.id)")
                XCTAssertFalse(group.line.isEmpty, "\(letter.id)/\(group.id)")
            }
            XCTAssertFalse(letter.delivery.isEmpty, letter.id)
        }
    }

    func testEveryLetterPlaysThrough() {
        for letter in pack.letters {
            var board = Board(letter: letter)
            for group in letter.groups {
                board.clearSelection()
                for card in group.cards { board.toggle(card) }
                XCTAssertEqual(board.seal(), .correct(group), "\(letter.id)/\(group.id)")
            }
            XCTAssertTrue(board.isFinished, letter.id)
            XCTAssertEqual(board.stamps, Board.startingStamps, letter.id)
        }
    }

    func testBlotsAreClearedByAnotherGroup() {
        for letter in pack.letters {
            for blot in letter.blots {
                let own = letter.group(containing: blot.card)
                XCTAssertNotNil(own, "\(letter.id): blot on a card that is not on the board")
                XCTAssertNotNil(letter.group(id: blot.clearedBy), "\(letter.id): unknown clearing group")
                XCTAssertNotEqual(own?.id, blot.clearedBy, "\(letter.id): a blot cannot be cleared by its own group")
                XCTAssertEqual(blot.mask.count, blot.card.count, "\(letter.id): mask length")
            }
        }
    }

    /// Exactly one way to split the cards, counting the declared near-misses.
    func testEveryLetterHasOneSplit() {
        for letter in pack.letters {
            XCTAssertEqual(Self.countSplits(letter), 1, letter.id)
        }
    }

    static func countSplits(_ letter: Letter) -> Int {
        var options: [(String, [String])] = []
        for group in letter.groups {
            for card in group.cards {
                let extra = (letter.alsoFits[card] ?? []).filter { $0 != group.id }
                options.append((card, [group.id] + extra))
            }
        }
        options.sort { $0.1.count < $1.1.count }
        var room = Dictionary(uniqueKeysWithValues: letter.groups.map { ($0.id, 4) })
        var found = 0
        func place(_ index: Int) {
            if found > 1 { return }
            if index == options.count {
                found += 1
                return
            }
            for groupID in options[index].1 where (room[groupID] ?? 0) > 0 {
                room[groupID, default: 0] -= 1
                place(index + 1)
                room[groupID, default: 0] += 1
            }
        }
        place(0)
        return found
    }
}
