import XCTest
@testable import Undelivered

final class BoardTests: XCTestCase {
    /// A small fixed letter, independent of the bundled pack.
    static let fixture = Letter(
        id: "test-01", chapter: 1, number: 1, from: "A", to: "B", date: "May 1979",
        greeting: "Dear B,", closing: "— A.", delivery: "Delivered.",
        groups: [
            LetterGroup(id: "fish", title: "Fish", tier: 1, cards: ["COD", "HAKE", "LING", "SOLE"], line: "Fish."),
            LetterGroup(id: "trees", title: "Trees", tier: 1, cards: ["OAK", "ASH", "ELM", "YEW"], line: "Trees."),
            LetterGroup(id: "birds", title: "Birds", tier: 2, cards: ["WREN", "KITE", "ROOK", "TERN"], line: "Birds."),
            LetterGroup(id: "gems", title: "Gems", tier: 3, cards: ["RUBY", "OPAL", "JADE", "ONYX"], line: "Gems."),
        ],
        blots: [Blot(card: "OPAL", mask: "_P_L", clearedBy: "fish")]
    )

    private func select(_ board: inout Board, _ cards: [String]) {
        board.clearSelection()
        for card in cards { board.toggle(card) }
    }

    func testNewBoardHoldsEveryCardOnceInAStableOrder() {
        let board = Board(letter: Self.fixture)
        XCTAssertEqual(board.order.count, 16)
        XCTAssertEqual(Set(board.order), Set(Self.fixture.cards))
        XCTAssertEqual(board.order, Board(letter: Self.fixture).order, "same letter, same order on every launch")
        XCTAssertNotEqual(board.order, Self.fixture.cards, "cards are not laid out group by group")
        XCTAssertEqual(board.stamps, Board.startingStamps)
    }

    func testAtMostFourCardsSelected() {
        var board = Board(letter: Self.fixture)
        for card in ["COD", "HAKE", "LING", "SOLE"] { XCTAssertTrue(board.toggle(card)) }
        XCTAssertFalse(board.toggle("OAK"))
        XCTAssertEqual(board.selected.count, 4)
        XCTAssertTrue(board.toggle("COD"), "tapping a picked card unpicks it")
        XCTAssertEqual(board.selected.count, 3)
        XCTAssertEqual(board.seal(), .needFour)
    }

    func testCorrectSealRestoresTheLine() {
        var board = Board(letter: Self.fixture)
        select(&board, ["SOLE", "COD", "LING", "HAKE"])
        XCTAssertEqual(board.seal(), .correct(Self.fixture.groups[0]))
        XCTAssertEqual(board.solved, ["fish"])
        XCTAssertEqual(board.order.count, 12)
        XCTAssertTrue(board.selected.isEmpty)
        XCTAssertEqual(board.stamps, Board.startingStamps, "a right seal costs nothing")
        XCTAssertFalse(board.toggle("COD"), "sealed cards leave the table")
    }

    func testWrongSealCostsAStampAndKeepsTheSelection() {
        var board = Board(letter: Self.fixture)
        select(&board, ["COD", "OAK", "WREN", "RUBY"])
        XCTAssertEqual(board.seal(), .wrong)
        XCTAssertEqual(board.stamps, Board.startingStamps - 1)
        XCTAssertEqual(board.mistakes, 1)
        XCTAssertEqual(board.selected.count, 4)
    }

    func testOneAwayWhenThreeBelongTogether() {
        var board = Board(letter: Self.fixture)
        select(&board, ["COD", "HAKE", "LING", "OAK"])
        XCTAssertEqual(board.seal(), .oneAway)
        XCTAssertEqual(board.stamps, Board.startingStamps - 1)
    }

    func testTheSameWrongFourTwiceIsFree() {
        var board = Board(letter: Self.fixture)
        select(&board, ["COD", "HAKE", "LING", "OAK"])
        _ = board.seal()
        select(&board, ["OAK", "LING", "HAKE", "COD"])
        XCTAssertEqual(board.seal(), .alreadyTried)
        XCTAssertEqual(board.stamps, Board.startingStamps - 1)
    }

    func testNoStampsNoSeal() {
        var board = Board(letter: Self.fixture)
        let wrongFours = [["COD", "OAK", "WREN", "RUBY"], ["HAKE", "ASH", "KITE", "OPAL"],
                          ["LING", "ELM", "ROOK", "JADE"], ["SOLE", "YEW", "TERN", "ONYX"]]
        for four in wrongFours {
            select(&board, four)
            _ = board.seal()
        }
        XCTAssertEqual(board.stamps, 0)
        XCTAssertTrue(board.isOutOfStamps)
        select(&board, ["COD", "HAKE", "LING", "SOLE"])
        XCTAssertEqual(board.seal(), .outOfStamps)
        board.addStamp()
        XCTAssertEqual(board.seal(), .correct(Self.fixture.groups[0]))
    }

    func testInkBlotClearsWhenItsGroupIsSealed() {
        var board = Board(letter: Self.fixture)
        XCTAssertTrue(board.isBlotted("OPAL"))
        XCTAssertEqual(board.label(for: "OPAL"), "_P_L")
        XCTAssertEqual(board.label(for: "RUBY"), "RUBY")
        select(&board, ["COD", "HAKE", "LING", "SOLE"])
        _ = board.seal()
        XCTAssertFalse(board.isBlotted("OPAL"))
        XCTAssertEqual(board.label(for: "OPAL"), "OPAL")
    }

    func testFinishedAfterEveryGroup() {
        var board = Board(letter: Self.fixture)
        for group in Self.fixture.groups {
            select(&board, group.cards)
            XCTAssertEqual(board.seal(), .correct(group))
        }
        XCTAssertTrue(board.isFinished)
        XCTAssertTrue(board.order.isEmpty)
        XCTAssertEqual(board.seal(), .finished)
        XCTAssertFalse(board.isOutOfStamps)
    }

    func testSavedRunRestoresTheTable() {
        var board = Board(letter: Self.fixture)
        select(&board, ["COD", "HAKE", "LING", "OAK"])
        _ = board.seal()
        select(&board, ["OAK", "ASH", "ELM", "YEW"])
        _ = board.seal()
        board.shuffle()
        let restored = Board(letter: Self.fixture, saved: board.saved)
        XCTAssertEqual(restored.order, board.order)
        XCTAssertEqual(restored.solved, ["trees"])
        XCTAssertEqual(restored.stamps, board.stamps)
        XCTAssertEqual(restored.mistakes, 1)
        XCTAssertEqual(restored.tried, board.tried)
    }

    func testSavedRunSurvivesChangedContent() {
        let stale = SavedRun(letterID: "test-01", order: ["COD", "GONE", "COD"], solved: ["fish", "nope", "fish"],
                             stamps: -2, mistakes: 1, tried: [])
        let board = Board(letter: Self.fixture, saved: stale)
        XCTAssertEqual(board.solved, ["fish"])
        XCTAssertEqual(board.order.count, 12)
        XCTAssertEqual(Set(board.order).count, 12)
        XCTAssertEqual(board.stamps, 0)
    }

    func testSealedGroupsKeepSealOrder() {
        var board = Board(letter: Self.fixture)
        select(&board, Self.fixture.groups[2].cards)
        _ = board.seal()
        select(&board, Self.fixture.groups[0].cards)
        _ = board.seal()
        XCTAssertEqual(board.solvedGroups.map(\.id), ["birds", "fish"])
        XCTAssertEqual(board.revealed, ["birds", "fish"])
    }
}
