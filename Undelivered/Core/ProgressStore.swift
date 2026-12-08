import Foundation

struct ProgressData: Codable, Equatable {
    /// Delivered letter ids, in delivery order.
    var delivered: [String] = []
    var seenPrologue = false
    /// The letter on the table, if one is half-restored.
    var run: SavedRun? = nil

    init() {}

    /// Every key is optional so files written by older builds still load.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        delivered = try c.decodeIfPresent([String].self, forKey: .delivered) ?? []
        seenPrologue = try c.decodeIfPresent(Bool.self, forKey: .seenPrologue) ?? false
        run = try c.decodeIfPresent(SavedRun.self, forKey: .run)
    }
}

/// Progress lives in one JSON file in Application Support. No accounts, no server.
final class ProgressStore: ObservableObject {
    @Published private(set) var data: ProgressData
    private let fileURL: URL?

    static var defaultURL: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("progress.json")
    }

    /// `fileURL: nil` keeps everything in memory (tests, CI screenshots).
    init(fileURL: URL? = ProgressStore.defaultURL, seed: ProgressData? = nil) {
        self.fileURL = fileURL
        if let seed {
            data = seed
        } else if let fileURL, let raw = try? Data(contentsOf: fileURL),
                  let decoded = try? JSONDecoder().decode(ProgressData.self, from: raw) {
            data = decoded
        } else {
            data = ProgressData()
        }
    }

    func isDelivered(_ id: String) -> Bool {
        data.delivered.contains(id)
    }

    /// The first letter in the pack that has not been delivered.
    func next(in pack: LetterPack) -> Letter? {
        pack.letters.first { !isDelivered($0.id) }
    }

    func savedRun(for id: String) -> SavedRun? {
        guard let run = data.run, run.letterID == id else { return nil }
        return run
    }

    func save(_ run: SavedRun) {
        data.run = run
        persist()
    }

    func clearRun(_ id: String) {
        guard data.run?.letterID == id else { return }
        data.run = nil
        persist()
    }

    func deliver(_ id: String) {
        if !data.delivered.contains(id) {
            data.delivered.append(id)
        }
        if data.run?.letterID == id {
            data.run = nil
        }
        persist()
    }

    func markPrologueSeen() {
        data.seenPrologue = true
        persist()
    }

    private func persist() {
        guard let fileURL else { return }
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            let raw = try JSONEncoder().encode(data)
            try raw.write(to: fileURL, options: .atomic)
        } catch {
            print("Progress not saved: \(error)")
        }
    }
}
