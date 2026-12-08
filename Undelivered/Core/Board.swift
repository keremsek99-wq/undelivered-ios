import Foundation

/// SplitMix64: a small seeded generator, so a letter's card order is the same on every device.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

enum StableHash {
    /// FNV-1a. Swift's own hashValue changes per launch, this does not.
    static func fnv1a(_ text: String) -> UInt64 {
        var hash: UInt64 = 0xCBF2_9CE4_8422_2325
        for byte in text.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x0000_0100_0000_01B3
        }
        return hash
    }
}

/// A letter left half-restored, so the app reopens where the player stopped.
struct SavedRun: Codable, Equatable {
    var letterID: String
    var order: [String]
    var solved: [String]
    var stamps: Int
    var mistakes: Int
    var tried: [[String]]
}

enum SealResult: Equatable {
    case correct(LetterGroup)
    /// Wrong, but three of the four belong together.
    case oneAway
    case wrong
    /// The same wrong four again: no stamp is taken.
    case alreadyTried
    case needFour
    case outOfStamps
    case finished
}

/// The rules of one letter: pick four cards, seal them; a wrong seal costs a stamp.
struct Board: Equatable {
    static let startingStamps = 4

    let letter: Letter
    /// Cards still on the table, in grid order.
    private(set) var order: [String]
    private(set) var selected: Set<String> = []
    /// Solved group ids, in the order they were sealed.
    private(set) var solved: [String] = []
    private(set) var stamps = Board.startingStamps
    private(set) var mistakes = 0
    private(set) var tried: Set<Set<String>> = []
    private var shuffles: UInt64 = 0

    init(letter: Letter) {
        self.letter = letter
        var rng = SeededGenerator(seed: StableHash.fnv1a(letter.id))
        order = letter.cards.shuffled(using: &rng)
    }

    init(letter: Letter, saved: SavedRun) {
        self.letter = letter
        let groupIDs = Set(letter.groups.map(\.id))
        var seen = Set<String>()
        let solvedIDs = saved.solved.filter { groupIDs.contains($0) && seen.insert($0).inserted }
        let solvedCards = Set(letter.groups.filter { solvedIDs.contains($0.id) }.flatMap(\.cards))
        let remaining = letter.cards.filter { !solvedCards.contains($0) }
        let remainingSet = Set(remaining)
        var kept: [String] = []
        for card in saved.order where remainingSet.contains(card) && !kept.contains(card) {
            kept.append(card)
        }
        // Cards the saved order does not know (content changed since) go to the end.
        order = kept + remaining.filter { !kept.contains($0) }
        solved = solvedIDs
        stamps = max(0, saved.stamps)
        mistakes = max(0, saved.mistakes)
        tried = Set(saved.tried.map { Set($0) })
    }

    var isFinished: Bool { solved.count == letter.groups.count }
    var isOutOfStamps: Bool { stamps == 0 && !isFinished }
    var solvedGroups: [LetterGroup] { solved.compactMap { letter.group(id: $0) } }
    var revealed: Set<String> { Set(solved) }

    /// Selects or deselects a card. At most four at a time. Returns whether anything changed.
    @discardableResult
    mutating func toggle(_ card: String) -> Bool {
        guard !isFinished, order.contains(card) else { return false }
        if selected.contains(card) {
            selected.remove(card)
            return true
        }
        guard selected.count < 4 else { return false }
        selected.insert(card)
        return true
    }

    mutating func clearSelection() {
        selected = []
    }

    mutating func shuffle() {
        shuffles += 1
        var rng = SeededGenerator(seed: StableHash.fnv1a(letter.id) &+ shuffles)
        order.shuffle(using: &rng)
    }

    mutating func seal() -> SealResult {
        if isFinished { return .finished }
        if stamps == 0 { return .outOfStamps }
        guard selected.count == 4 else { return .needFour }
        let picked = selected
        if tried.contains(picked) { return .alreadyTried }
        let open = letter.groups.filter { !solved.contains($0.id) }
        if let group = open.first(where: { Set($0.cards) == picked }) {
            solved.append(group.id)
            order.removeAll { picked.contains($0) }
            selected = []
            return .correct(group)
        }
        tried.insert(picked)
        stamps -= 1
        mistakes += 1
        let best = open.map { Set($0.cards).intersection(picked).count }.max() ?? 0
        return best == 3 ? .oneAway : .wrong
    }

    /// A spare stamp (later: a rewarded ad).
    mutating func addStamp() {
        stamps += 1
    }

    func isBlotted(_ card: String) -> Bool {
        guard let blot = letter.blot(on: card) else { return false }
        return !solved.contains(blot.clearedBy)
    }

    /// What the card shows: the word, or its ink-blotted mask.
    func label(for card: String) -> String {
        guard isBlotted(card), let blot = letter.blot(on: card) else { return card }
        return blot.mask
    }

    var saved: SavedRun {
        SavedRun(letterID: letter.id, order: order, solved: solved, stamps: stamps, mistakes: mistakes,
                 tried: tried.map { $0.sorted() }.sorted { $0.joined(separator: "+") < $1.joined(separator: "+") })
    }

    #if DEBUG
    /// Screenshot presets only.
    mutating func debugSetStamps(_ count: Int) {
        stamps = max(0, count)
    }
    #endif
}
