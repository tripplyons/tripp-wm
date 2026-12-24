import AppKit

/// Decides whether launchd should start tripp-wm again after it quits.
///
/// The launch agent restarts tripp-wm only after an unsuccessful exit. System
/// Settings' "Quit & Reopen" sends an ordinary quit event after a permission
/// change, so quits from other processes exit with a failure status.
@MainActor
struct Termination {
    static let relaunchStatus: Int32 = 1

    /// Set when the user chooses Quit in tripp-wm's own menu.
    var userQuit = false

    /// Call while AppKit handles the quit request, when the event is current.
    func shouldRelaunch(for event: NSAppleEventDescriptor? = NSAppleEventManager.shared().currentAppleEvent) -> Bool {
        guard !userQuit,
              let event,
              event.eventClass == AEEventClass(kCoreEventClass),
              event.eventID == AEEventID(kAEQuitApplication)
        else { return false }
        let reason = event.attributeDescriptor(forKeyword: AEKeyword(kAEQuitReason))
        let sessionEnds = [
            kAELogOut, kAEReallyLogOut, kAERestart, kAEShutDown,
            kAEShowRestartDialog, kAEShowShutdownDialog,
        ].map { OSType($0) }
        guard let reason else { return true }
        return !sessionEnds.contains(reason.typeCodeValue) && !sessionEnds.contains(reason.enumCodeValue)
    }
}
