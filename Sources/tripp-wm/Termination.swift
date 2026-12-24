import AppKit

/// Decides whether launchd should start tripp-wm again after it quits.
///
/// The launch agent restarts tripp-wm only after an unsuccessful exit. System
/// Settings' "Quit & Reopen" sends a quit event after a permission change, so
/// quits from other processes exit with a failure status.
@MainActor
struct Termination {
    static let relaunchStatus: Int32 = 1

    /// Set when the user chooses Quit in tripp-wm's own menu.
    var userQuit = false

    /// Call while AppKit handles the quit request, when the event is current.
    func shouldRelaunch(for event: NSAppleEventDescriptor? = NSAppleEventManager.shared().currentAppleEvent) -> Bool {
        guard !userQuit, let event, Self.isQuit(event) else { return false }
        // Go by the sender, not the quit reason: other processes can send the
        // same reasons as a logout. loginwindow quits apps when a session ends.
        return Self.sender(of: event)?.bundleIdentifier != "com.apple.loginwindow"
    }

    /// The sender and reason of a quit event, for the log.
    static func describe(_ event: NSAppleEventDescriptor? = NSAppleEventManager.shared().currentAppleEvent) -> String {
        guard let event, isQuit(event) else { return "no quit event" }
        let pid = event.attributeDescriptor(forKeyword: AEKeyword(keySenderPIDAttr))?.int32Value
        let name = sender(of: event)?.bundleIdentifier ?? "unknown"
        let reason = event.attributeDescriptor(forKeyword: AEKeyword(kAEQuitReason))
            .map { NSFileTypeForHFSTypeCode($0.typeCodeValue) ?? "?" } ?? "none"
        return "sender \(name) (\(pid.map(String.init) ?? "no pid")), reason \(reason)"
    }

    private static func isQuit(_ event: NSAppleEventDescriptor) -> Bool {
        event.eventClass == AEEventClass(kCoreEventClass) && event.eventID == AEEventID(kAEQuitApplication)
    }

    private static func sender(of event: NSAppleEventDescriptor) -> NSRunningApplication? {
        event.attributeDescriptor(forKeyword: AEKeyword(keySenderPIDAttr))
            .flatMap { NSRunningApplication(processIdentifier: $0.int32Value) }
    }
}
