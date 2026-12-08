import Foundation
import TelemetryDeck

/// Anonymous gameplay analytics (TelemetryDeck). The only file that imports the SDK.
///
/// Sends game events only: letter ids, group ids, card words of a wrong guess, times and
/// counts. Nothing the player types, no names. Off when no app id is configured, in CI
/// screenshot runs and under unit tests.
@MainActor
enum Analytics {
    private(set) static var isOn = false

    static func start() {
        guard !isOn, !DebugFlags.screenshotMode, !runningTests, let appID else { return }
        TelemetryDeck.initialize(config: TelemetryDeck.Config(appID: appID))
        isOn = true
    }

    static func signal(_ name: String, _ parameters: [String: String] = [:]) {
        guard isOn else { return }
        TelemetryDeck.signal(name, parameters: parameters)
    }

    /// The app id from Info.plist (build setting TELEMETRYDECK_APP_ID); nil when unset.
    nonisolated static var appID: String? {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: "UndeliveredTelemetryAppID") as? String else {
            return nil
        }
        let id = raw.trimmingCharacters(in: .whitespaces)
        return id.isEmpty || id.hasPrefix("$(") ? nil : id
    }

    private static var runningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }
}

/// Signal names in one place. These feed the 05.01.2027 gate:
/// chapter-1 completion (Letter.delivered), wrong-guess rate per group (Guess.wrong vs
/// Group.sealed) and letter skip rate (Letter.read with seconds < 3).
@MainActor
enum Track {
    static func letterStarted(_ letter: String) {
        Analytics.signal("Letter.started", ["letter": letter])
    }

    static func groupSealed(letter: String, group: String, tier: Int, mistakes: Int) {
        Analytics.signal("Group.sealed", ["letter": letter, "group": group,
                                          "tier": "\(tier)", "mistakes": "\(mistakes)"])
    }

    /// `cards`: the four words, sorted and joined, so repeated wrong fours can be counted.
    static func guessWrong(letter: String, cards: Set<String>, oneAway: Bool) {
        Analytics.signal("Guess.wrong", ["letter": letter, "cards": cards.sorted().joined(separator: "+"),
                                         "oneAway": oneAway ? "true" : "false"])
    }

    /// choice: stamp, restart
    static func outOfStamps(letter: String, choice: String) {
        Analytics.signal("Letter.outOfStamps", ["letter": letter, "choice": choice])
    }

    static func letterDelivered(letter: String, seconds: Int, mistakes: Int) {
        Analytics.signal("Letter.delivered", ["letter": letter, "seconds": "\(seconds)",
                                              "mistakes": "\(mistakes)"])
    }

    /// Time spent on the restored letter before leaving it. Under 3 s counts as skipped.
    static func letterRead(letter: String, seconds: Int, fresh: Bool) {
        Analytics.signal("Letter.read", ["letter": letter, "seconds": "\(seconds)",
                                         "skipped": seconds < 3 ? "true" : "false",
                                         "fresh": fresh ? "true" : "false"])
    }

    static func prologueFinished() {
        Analytics.signal("Prologue.finished")
    }
}
