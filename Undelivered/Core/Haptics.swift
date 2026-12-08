import UIKit

enum Haptics {
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let notify = UINotificationFeedbackGenerator()

    static var enabled: Bool {
        UserDefaults.standard.object(forKey: AppSettings.hapticsKey) as? Bool ?? true
    }

    static func pick() { if enabled { light.impactOccurred(intensity: 0.5) } }
    static func oneAway() { if enabled { notify.notificationOccurred(.warning) } }
    static func wrong() { if enabled { notify.notificationOccurred(.error) } }
    static func sealed() { if enabled { notify.notificationOccurred(.success) } }
}

enum AppSettings {
    static let hapticsKey = "hapticsOn"
}

enum DebugFlags {
    /// CI screenshot runs pass -screen / -seedState; analytics stay off for them.
    static var screenshotMode: Bool {
        #if DEBUG
        let defaults = UserDefaults.standard
        return defaults.string(forKey: "screen") != nil || defaults.string(forKey: "seedState") != nil
        #else
        return false
        #endif
    }
}
