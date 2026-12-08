import Foundation

/// One group of four cards. Solving it restores `line` in the letter.
struct LetterGroup: Codable, Equatable, Hashable, Identifiable {
    let id: String
    let title: String
    /// 1 plain definition · 2 category with a near-miss · 3 pattern (SHORT ___) · 4 wordplay.
    let tier: Int
    let cards: [String]
    let line: String
}

/// An ink blot hides part of a card until another group is solved (chapter 2 rule).
struct Blot: Codable, Equatable, Hashable {
    let card: String
    /// Same length as the card; "_" marks a hidden letter (P__RL).
    let mask: String
    /// Group id whose solve clears the blot.
    let clearedBy: String
}

/// One undelivered letter = one level.
struct Letter: Codable, Equatable, Hashable, Identifiable {
    let id: String
    let chapter: Int
    let number: Int
    let from: String
    let to: String
    let date: String
    let greeting: String
    let closing: String
    /// What happens on the doorstep in 2026 (shown after delivery).
    let delivery: String
    let groups: [LetterGroup]
    /// Near-misses: card -> other group ids a fair player could argue for. Used by the checker.
    let alsoFits: [String: [String]]
    let blots: [Blot]

    init(id: String, chapter: Int, number: Int, from: String, to: String, date: String,
         greeting: String, closing: String, delivery: String, groups: [LetterGroup],
         alsoFits: [String: [String]] = [:], blots: [Blot] = []) {
        self.id = id
        self.chapter = chapter
        self.number = number
        self.from = from
        self.to = to
        self.date = date
        self.greeting = greeting
        self.closing = closing
        self.delivery = delivery
        self.groups = groups
        self.alsoFits = alsoFits
        self.blots = blots
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        chapter = try c.decode(Int.self, forKey: .chapter)
        number = try c.decode(Int.self, forKey: .number)
        from = try c.decode(String.self, forKey: .from)
        to = try c.decode(String.self, forKey: .to)
        date = try c.decode(String.self, forKey: .date)
        greeting = try c.decode(String.self, forKey: .greeting)
        closing = try c.decode(String.self, forKey: .closing)
        delivery = try c.decode(String.self, forKey: .delivery)
        groups = try c.decode([LetterGroup].self, forKey: .groups)
        alsoFits = try c.decodeIfPresent([String: [String]].self, forKey: .alsoFits) ?? [:]
        blots = try c.decodeIfPresent([Blot].self, forKey: .blots) ?? []
    }

    /// All 16 cards in group order.
    var cards: [String] { groups.flatMap(\.cards) }

    func group(id: String) -> LetterGroup? {
        groups.first { $0.id == id }
    }

    func group(containing card: String) -> LetterGroup? {
        groups.first { $0.cards.contains(card) }
    }

    func blot(on card: String) -> Blot? {
        blots.first { $0.card == card }
    }
}

/// The bundled letters (Resources/letters.json), in play order.
struct LetterPack {
    let letters: [Letter]

    static let shared = LetterPack.load()

    private struct File: Decodable {
        let version: Int
        let letters: [Letter]
    }

    static func load(bundle: Bundle = .main) -> LetterPack {
        guard let url = bundle.url(forResource: "letters", withExtension: "json"),
              let raw = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(File.self, from: raw) else {
            assertionFailure("letters.json missing or unreadable")
            return LetterPack(letters: [])
        }
        return LetterPack(letters: file.letters)
    }

    func letter(id: String) -> Letter? {
        letters.first { $0.id == id }
    }

    var chapters: [Int] {
        Array(Set(letters.map(\.chapter))).sorted()
    }

    func letters(in chapter: Int) -> [Letter] {
        letters.filter { $0.chapter == chapter }
    }
}
