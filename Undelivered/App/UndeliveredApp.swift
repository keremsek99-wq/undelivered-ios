import SwiftUI

@main
struct UndeliveredApp: App {
    @StateObject private var progress = UndeliveredApp.makeProgress()

    init() {
        Analytics.start()
    }

    var body: some Scene {
        WindowGroup {
            HomeView(initialRoutes: UndeliveredApp.debugRoutes(), forcePrologue: UndeliveredApp.debugPrologue())
                .environmentObject(progress)
                .preferredColorScheme(.light)
        }
    }

    /// Debug launch arguments for CI screenshots:
    ///   -seedState empty|sample
    ///   -screen home|prologue|letter|midway|oneaway|outofstamps|delivered
    ///   -letter c1-06, -solve box,xmas (group ids sealed before the shot)
    private static func makeProgress() -> ProgressStore {
        #if DEBUG
        switch UserDefaults.standard.string(forKey: "seedState") {
        case "empty":
            return ProgressStore(fileURL: nil, seed: ProgressData())
        case "sample":
            var data = ProgressData()
            data.seenPrologue = true
            data.delivered = LetterPack.shared.letters.prefix(1).map(\.id)
            return ProgressStore(fileURL: nil, seed: data)
        default:
            break
        }
        #endif
        return ProgressStore()
    }

    private static func debugRoutes() -> [Route] {
        #if DEBUG
        let defaults = UserDefaults.standard
        let id = defaults.string(forKey: "letter") ?? LetterPack.shared.letters.first?.id ?? ""
        let solve = (defaults.string(forKey: "solve") ?? "").split(separator: ",").map(String.init)
        switch defaults.string(forKey: "screen") {
        case "letter": return [.letter(id, solve.isEmpty ? .none : .solved(solve))]
        case "midway": return [.letter(id, .midway)]
        case "oneaway": return [.letter(id, .oneAway)]
        case "outofstamps": return [.letter(id, .outOfStamps)]
        case "delivered": return [.delivered(id, fresh: true)]
        default: return []
        }
        #else
        return []
        #endif
    }

    private static func debugPrologue() -> Bool {
        #if DEBUG
        return UserDefaults.standard.string(forKey: "screen") == "prologue"
        #else
        return false
        #endif
    }
}
