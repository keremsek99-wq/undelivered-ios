import XCTest
@testable import Undelivered

@MainActor
final class AnalyticsTests: XCTestCase {
    /// Unit tests must never send signals, whatever app id the build carries.
    func testOffUnderUnitTests() {
        Analytics.start()
        XCTAssertFalse(Analytics.isOn)
        Track.letterStarted("c1-01")   // no-op, must not crash
    }
}
