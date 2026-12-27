import XCTest

/// Spec: ⌃ held when ⌥ is released keeps the switcher open; no delay.
final class ControlHoldLatchTests: XCTestCase {
    private func stays(_ latch: ControlHoldLatch, control: Bool = true, already: Bool = false, holdUsesControl: Bool = false) -> Bool {
        latch.staysOpenAtRelease(controlDown: control, alreadyStaysOpen: already, holdUsesControl: holdUsesControl)
    }

    func testControlDownAtTheReleaseKeepsTheSwitcherOpen() {
        var latch = ControlHoldLatch()
        latch.modifiersRecorded(controlDown: true)
        XCTAssertTrue(stays(latch))
    }

    func testControlReleasedBeforeTheReleaseDoesNot() {
        var latch = ControlHoldLatch()
        latch.modifiersRecorded(controlDown: true)
        latch.modifiersRecorded(controlDown: false)
        XCTAssertFalse(stays(latch, control: false))
    }

    func testControlWithAKeyIsAChordNotAHold() {
        var latch = ControlHoldLatch()
        latch.modifiersRecorded(controlDown: true)
        latch.keyDownRecorded()
        XCTAssertFalse(stays(latch))
    }

    func testControlHeldSinceBeforeTheSwitchingKeyIsNotAHold() {
        var latch = ControlHoldLatch()
        latch.modifiersRecorded(controlDown: true)
        latch.keyDownRecorded()                      // ⇥ pressed with ⌃ already down
        latch.modifiersRecorded(controlDown: true)   // another modifier change, ⌃ still down
        XCTAssertFalse(stays(latch))
    }

    func testPressingControlAgainAfterAChordCounts() {
        var latch = ControlHoldLatch()
        latch.modifiersRecorded(controlDown: true)
        latch.keyDownRecorded()
        latch.modifiersRecorded(controlDown: false)
        latch.modifiersRecorded(controlDown: true)
        XCTAssertTrue(stays(latch))
    }

    func testNoHoldWhenSearchAlreadyKeepsItOpenOrTheHoldShortcutUsesControl() {
        var latch = ControlHoldLatch()
        latch.modifiersRecorded(controlDown: true)
        XCTAssertFalse(stays(latch, already: true))
        XCTAssertFalse(stays(latch, holdUsesControl: true))
    }
}
