import XCTest
@testable import FadeCore

private final class FakePanel: BrightnessDevice {
    var level = 0.74
    var writes: [Double] = []
    var failing = false
    func read() -> Double? { level }
    func write(_ value: Double) -> Bool {
        guard !failing else { return false }
        level = value
        writes.append(value)
        return true
    }
}

final class FadeTests: XCTestCase {
    func testHIDReport() {
        XCTAssertEqual(HingeReport.degrees([1, 118, 0, 0], count: 3), 118)
        XCTAssertEqual(HingeReport.degrees([1, 0, 0], count: 3), 0)
        XCTAssertNil(HingeReport.degrees([2, 1, 0], count: 3))
        XCTAssertNil(HingeReport.degrees([1, 0, 1], count: 3))
        XCTAssertNil(HingeReport.degrees([1, 10], count: 3))
        XCTAssertNil(HingeReport.degrees([1, 10, 0], count: 2))
    }

    func testCurveLimitsAndMonotonicity() {
        for start in [35.0, 68, 85] {
            let positions = (0...180).map { Transition.position(degrees: $0, start: start) }
            XCTAssertEqual(positions[10], 1)
            XCTAssertEqual(positions[Int(start)], 0)
            XCTAssertEqual(positions.sorted(by: >), positions)
            XCTAssertTrue(positions.allSatisfy((0...1).contains))
        }
    }

    func testReversalIsContinuous() {
        var t = Transition()
        t.follow(1, at: 0)
        t.advance(to: 0.04)
        let middle = t.progress
        XCTAssertTrue(middle > 0 && middle < 1)
        t.follow(0, at: 0.04)
        t.advance(to: 0.06)
        XCTAssertTrue(t.progress > 0 && t.progress < middle)
        t.advance(to: 1)
        XCTAssertFalse(t.animating)
        XCTAssertEqual(t.progress, 0)
    }

    func testPreviewFinishesAndAllowsRepetition() {
        var t = Transition()
        for start in [0.0, 2.0] {
            t.preview(at: start)
            t.advance(to: start + 0.82)
            XCTAssertEqual(t.progress, 1)
            t.advance(to: start + 1.8)
            XCTAssertEqual(t.progress, 0)
            XCTAssertFalse(t.animating)
        }
    }

    func testMissingOrStuckSensorClearsAndRearms() {
        var guardrail = HingeGuard()
        XCTAssertEqual(guardrail.target(degrees: 0, start: 68, at: 0), 1)
        XCTAssertEqual(guardrail.target(degrees: 1, start: 68, at: 3.1), 0)
        XCTAssertEqual(guardrail.target(degrees: 0, start: 68, at: 4), 0)
        XCTAssertEqual(guardrail.target(degrees: 120, start: 68, at: 5), 0)
        XCTAssertEqual(guardrail.target(degrees: 8, start: 68, at: 6), 1)
        XCTAssertEqual(guardrail.target(degrees: nil, start: 68, at: 7), 0)
    }

    func testOpenLidDoesNotWrite() {
        let session = BrightnessSession(), panel = FakePanel()
        session.apply(progress: 0, to: panel)
        XCTAssertTrue(panel.writes.isEmpty)
        XCTAssertNil(session.original)
    }

    func testCloseSleepDisconnectAndWake() {
        let session = BrightnessSession(), panel = FakePanel()
        var t = Transition()
        for degree in stride(from: 118, through: 0, by: -2) {
            let time = Double(118 - degree) / 160
            t.follow(Transition.position(degrees: degree, start: 68), at: time)
            t.advance(to: time)
            session.apply(progress: t.progress, to: panel)
        }
        XCTAssertEqual(panel.writes.sorted(by: >), panel.writes)
        XCTAssertLessThan(panel.level, 0.02)
        XCTAssertEqual(session.apply(progress: 0, to: nil), .unavailable)
        XCTAssertEqual(session.original, 0.74)
        session.reconnect()
        panel.level = 0.36
        panel.writes = []
        t = Transition()
        t.reveal(at: 3)
        for i in 0...45 {
            t.advance(to: 3 + Double(i) / 60)
            session.apply(progress: t.progress, to: panel)
        }
        XCTAssertEqual(panel.writes.sorted(), panel.writes)
        XCTAssertEqual(panel.level, 0.74)
        XCTAssertNil(session.original)
    }

    func testReopeningBeforeFullWakeFollowsAngle() {
        var t = Transition()
        t.reveal(at: 0)
        t.follow(0.65, at: 0.1)
        t.advance(to: 0.5)
        XCTAssertEqual(t.progress, 0.65)
        t.advance(to: 1)
        XCTAssertFalse(t.animating)
    }

    func testManualChangeWins() {
        let session = BrightnessSession(), panel = FakePanel()
        session.apply(progress: 0.5, to: panel)
        panel.level = 0.47
        XCTAssertEqual(session.apply(progress: 0.8, to: panel), .overridden)
        XCTAssertNil(session.original)
        session.apply(progress: 0, to: panel)
        XCTAssertEqual(panel.level, 0.47)
    }

    func testExitOrDisableRestoresEvenAfterTransientFailure() {
        let session = BrightnessSession(), panel = FakePanel()
        session.apply(progress: 0.8, to: panel)
        panel.failing = true
        XCTAssertEqual(session.apply(progress: 0, to: panel), .unavailable)
        XCTAssertEqual(session.original, 0.74)
        panel.failing = false
        XCTAssertEqual(session.apply(progress: 0, to: panel), .success)
        XCTAssertEqual(panel.level, 0.74)
        XCTAssertNil(session.original)
    }

    func testFreshBaselineForEachCycle() {
        let session = BrightnessSession(), panel = FakePanel()
        for level in [0.9, 0.43, 0.0] {
            panel.level = level
            session.apply(progress: 0.8, to: panel)
            XCTAssertEqual(panel.level, level * 0.2, accuracy: 1e-6)
            session.apply(progress: 0, to: panel)
            XCTAssertEqual(panel.level, level)
        }
    }
}

final class LanguageTests: XCTestCase {
    func testEnglishDefaultAndStoredPreference() {
        XCTAssertEqual(Language(preference: nil), .english)
        XCTAssertEqual(Language(preference: "unknown"), .english)
        XCTAssertEqual(Language(preference: "ru"), .russian)
        XCTAssertEqual(Language(preference: "en"), .english)
    }

    func testCompleteTranslation() {
        for phrase in Phrase.allCases {
            let en = Language.english.text(phrase)
            let ru = Language.russian.text(phrase)
            XCTAssertFalse(en.isEmpty)
            XCTAssertNotEqual(en, ru)
            XCTAssertNil(en.range(of: "[А-Яа-яЁё]", options: .regularExpression))
            XCTAssertNotNil(ru.range(of: "[А-Яа-яЁё]", options: .regularExpression))
        }
        XCTAssertEqual(Language.english.angle(91), "Lid angle · 91°")
        XCTAssertEqual(Language.russian.angle(91), "Крышка открыта на 91°")
    }
}
