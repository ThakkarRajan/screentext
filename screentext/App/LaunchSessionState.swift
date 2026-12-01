import AppKit
import Darwin

/// Whether this process should skip the main window.
/// Login item, SMAppService, or session resume (restart / re-login / shutdown → reopen windows).
struct MainWindowLaunchPolicy: Equatable {
    var eventID: AEEventID
    var propData: OSType?
    var restoreState: OSType?
    var isDefaultLaunch: Bool
    var parentExecutable: String?

    var suppressMainWindow: Bool {
        if Self.isLoginWindow(parentExecutable) { return true }
        let systemLaunch = eventID == kAEOpenApplication || eventID == kAEReopenApplication
        guard systemLaunch else { return false }
        if propData == keyAELaunchedAsLogInItem || propData == keyAELaunchedAsServiceItem {
            return true
        }
        // Resume asked to put windows back. A Finder / Spotlight open is the default launch.
        return !isDefaultLaunch && restoreState == kAEYes
    }

    static func isLoginWindow(_ path: String?) -> Bool {
        guard let path, !path.isEmpty else { return false }
        return URL(fileURLWithPath: path).lastPathComponent == "loginwindow"
    }
}

enum AppleEventFacts {
    static func code(_ descriptor: NSAppleEventDescriptor?) -> OSType? {
        guard let descriptor else { return nil }
        switch descriptor.descriptorType {
        case typeEnumerated:
            return descriptor.enumCodeValue
        case typeType:
            return descriptor.typeCodeValue
        case typeBoolean:
            return descriptor.booleanValue ? kAEYes : kAENo
        default:
            let enumerated = descriptor.enumCodeValue
            if enumerated != 0 { return enumerated }
            let typed = descriptor.typeCodeValue
            return typed == 0 ? nil : typed
        }
    }
}

enum LaunchParent {
    static func executablePath(pid: pid_t = getppid()) -> String? {
        var buffer = [CChar](repeating: 0, count: Int(MAXPATHLEN))
        let length = buffer.withUnsafeMutableBufferPointer { pointer -> Int32 in
            guard let base = pointer.baseAddress else { return 0 }
            return proc_pidpath(pid, base, UInt32(pointer.count))
        }
        guard length > 0 else { return nil }
        return String(cString: buffer)
    }
}

enum LaunchSessionState {
    static var hasShownReadyNotice = false
    static var didPresentMainWindowThisSession = false
    /// False until `applicationDidFinishLaunching` has read the launch reason.
    static var didCaptureLaunchPolicy = false
    /// Stays set for this process. Blocks the automatic main window only.
    static var suppressLaunchPresentation = false
    /// Short block so a resume `reopen` does not flash the window. Dock clicks after it clears still open.
    static var suppressReopenBurst = false

    static func noteExplicitSystemLaunch(_ event: NSAppleEventDescriptor?) {
        let decision = MainWindowLaunchPolicy(
            eventID: event?.eventID ?? 0,
            propData: AppleEventFacts.code(event?.paramDescriptor(forKeyword: keyAEPropData)),
            restoreState: nil,
            isDefaultLaunch: true,
            parentExecutable: LaunchParent.executablePath()
        )
        if decision.suppressMainWindow {
            suppressLaunchPresentation = true
            suppressReopenBurst = true
        }
    }

    static func capture(event: NSAppleEventDescriptor?, isDefaultLaunch: Bool) {
        let decision = MainWindowLaunchPolicy(
            eventID: event?.eventID ?? 0,
            propData: AppleEventFacts.code(event?.paramDescriptor(forKeyword: keyAEPropData)),
            restoreState: AppleEventFacts.code(event?.paramDescriptor(forKeyword: keyAERestoreAppState)),
            isDefaultLaunch: isDefaultLaunch,
            parentExecutable: LaunchParent.executablePath()
        )
        if decision.suppressMainWindow {
            suppressLaunchPresentation = true
            suppressReopenBurst = true
        }
        didCaptureLaunchPolicy = true
    }
}
