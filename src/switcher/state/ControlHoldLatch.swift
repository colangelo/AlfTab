import Foundation

/// The "stay open" hold: ⌃ held when the hold modifier (⌥) is released keeps the switcher open,
/// so the arrows, ⌃H/J/K/L or ⌃N/P keep moving the selection, Return focuses and Escape closes. No delay: what counts
/// is the moment ⌥ comes up. ⌃ pressed with a key (⌃J to move, ⌃W to close) is a chord, not a hold, so any key-down
/// after ⌃ went down spoils it until ⌃ is released.
///
/// It is fed in physical order, from the event tap (`ModifierReleaseLog.record` / `recordKeyDown`), because the
/// release can be handled before a key pressed just before it; and it is only read when the release is handled, so
/// it never toggles the session's stay-open flag back and forth. Pure: the caller adds the lock.
struct ControlHoldLatch {
    private var controlDown = false
    /// ⌃ is down and no key has been pressed since it went down.
    private(set) var clean = false

    mutating func modifiersRecorded(controlDown down: Bool) {
        if down && !controlDown { clean = true }
        if !down { clean = false }
        controlDown = down
    }

    mutating func keyDownRecorded() {
        clean = false
    }

    /// Asked when the hold modifier's release is handled: true when the switcher should stay open.
    /// `alreadyStaysOpen`: search mode already keeps it open. `holdUsesControl`: a ⌃⇥ shortcut has no separate ⌃ hold.
    func staysOpenAtRelease(controlDown: Bool, alreadyStaysOpen: Bool, holdUsesControl: Bool) -> Bool {
        controlDown && clean && !alreadyStaysOpen && !holdUsesControl
    }
}
