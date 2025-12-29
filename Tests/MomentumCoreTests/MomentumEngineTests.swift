import XCTest
@testable import MomentumCore

final class MomentumEngineTests: XCTestCase {
    func testStatusActiveWithinCycle() {
        let engine = MomentumEngine()
        let now = Date()
        let lastSession = Calendar.current.date(byAdding: .day, value: -7, to: now)!
        let summary = engine.compute(
            client: Client(name: "Test"),
            sessions: [Session(clientId: UUID(), date: lastSession, price: 80)],
            now: now,
            settings: AppSettings(expiringThresholdDays: 7)
        ).summary

        XCTAssertEqual(summary.momentumStatus, .soon)
    }

    func testStatusPausedAfterCycle() {
        let engine = MomentumEngine()
        let now = Date()
        let lastSession = Calendar.current.date(byAdding: .day, value: -40, to: now)!
        let summary = engine.compute(
            client: Client(name: "Test"),
            sessions: [Session(clientId: UUID(), date: lastSession, price: 80)],
            now: now,
            settings: AppSettings()
        ).summary

        XCTAssertEqual(summary.momentumStatus, .paused)
    }

    func testFixedStatusAfterFiveSessions() {
        let engine = MomentumEngine()
        let sessions = (0..<5).map { offset in
            Session(clientId: UUID(), date: Calendar.current.date(byAdding: .day, value: -offset, to: Date())!, price: 40)
        }
        let summary = engine.compute(
            client: Client(name: "Test"),
            sessions: sessions,
            settings: AppSettings()
        ).summary

        XCTAssertEqual(summary.momentumStatus, .fixed)
        XCTAssertEqual(summary.currentPrice, 40)
    }

    func testResetToBaseAfterPause() {
        let engine = MomentumEngine()
        let now = Date()
        let lastSession = Calendar.current.date(byAdding: .day, value: -40, to: now)!
        let sessions = [Session(clientId: UUID(), date: lastSession, price: 70)]
        let computed = engine.compute(
            client: Client(name: "Test"),
            sessions: sessions,
            now: now,
            settings: AppSettings(resetToBaseAfterPause: true)
        )

        XCTAssertEqual(computed.summary.momentumStatus, .paused)
        XCTAssertEqual(computed.nextSuggestedPrice, 80)
    }
}
