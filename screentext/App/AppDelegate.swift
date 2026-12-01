import AppKit
import ApplicationServices

enum MenuBarLaunchSupport {
    /// Control Center can hide menu bar items; on macOS 26 that can terminate accessory-only apps.
    static var menuBarItemHiddenBySystem: Bool {
        let defaults = UserDefaults.standard
        return defaults.dictionaryRepresentation().keys.contains { key in
            key.hasPrefix("NSStatusItem Visible")
                && (defaults.object(forKey: key) as? NSNumber)?.boolValue == false
        }
    }

    /// Accessory unless a titled window is open or the menu bar item is hidden (macOS 26 quit workaround).
    static func preferredActivationPolicy(
        hasVisibleTitledWindow: Bool,
        menuBarItemHiddenBySystem: Bool
    ) -> NSApplication.ActivationPolicy {
        if menuBarItemHiddenBySystem { return .regular }
        return hasVisibleTitledWindow ? .regular : .accessory
    }

    static func hasVisibleTitledWindow() -> Bool {
        NSApp.windows.contains { window in
            window.isVisible
                && window.styleMask.contains(.titled)
                && !(window is NSPanel)
        }
    }

    static func syncActivationPolicy() {
        NSApp.setActivationPolicy(
            preferredActivationPolicy(
                hasVisibleTitledWindow: hasVisibleTitledWindow(),
                menuBarItemHiddenBySystem: menuBarItemHiddenBySystem
            )
        )
    }

    static func applyLaunchPolicy() {
        syncActivationPolicy()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?

    func applicationWillFinishLaunching(_ notification: Notification) {
        // Menu bar app. Session resume (restart, re-login, shutdown → reopen windows)
        // must not bring this process back with its window. Open at Login still starts it.
        NSApp.disableRelaunchOnLogin()
        LaunchSessionState.noteExplicitSystemLaunch(NSAppleEventManager.shared().currentAppleEvent)
        terminateOtherInstances()
        ProcessInfo.processInfo.disableAutomaticTermination("Screen Text menu bar utility")
        MenuBarLaunchSupport.applyLaunchPolicy()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        LaunchSessionState.capture(
            event: NSAppleEventManager.shared().currentAppleEvent,
            isDefaultLaunch: Self.isDefaultLaunch(notification)
        )
        installStatusItem()
        registerOpenAndReopenAppleEvents()
        DispatchQueue.main.async {
            AppModelRef.current?.presentMainUIOnLaunchIfNeeded()
        }
        // shortcut: ignores Dock reopen for 2s after a system relaunch, extend if resume events arrive later
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            LaunchSessionState.suppressReopenBurst = false
        }
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        false
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        MainWindowController.shared.close()
        FeatureWindowController.shared.closePreview()
        return .terminateNow
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        AppModelRef.current?.syncPermissionsAfterSystemChange()
    }

    /// Dock icon while a window is open (regular activation policy).
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        guard !LaunchSessionState.suppressReopenBurst else { return true }
        AppModelRef.current?.openMainWindowFromExternalLaunch()
        return true
    }

    private func registerOpenAndReopenAppleEvents() {
        let manager = NSAppleEventManager.shared()
        manager.setEventHandler(
            self,
            andSelector: #selector(handleOpenAppleEvent(_:withReply:)),
            forEventClass: AEEventClass(kCoreEventClass),
            andEventID: AEEventID(kAEOpenApplication)
        )
        manager.setEventHandler(
            self,
            andSelector: #selector(handleReopenAppleEvent(_:withReply:)),
            forEventClass: AEEventClass(kCoreEventClass),
            andEventID: AEEventID(kAEReopenApplication)
        )
    }

    @objc private func handleOpenAppleEvent(_ event: NSAppleEventDescriptor, withReply reply: NSAppleEventDescriptor) {
        LaunchSessionState.noteExplicitSystemLaunch(event)
        DispatchQueue.main.async {
            AppModelRef.current?.presentMainUIOnLaunchIfNeeded()
        }
    }

    /// Finder, Launchpad, or Spotlight while Screen Text is already running.
    @objc private func handleReopenAppleEvent(_ event: NSAppleEventDescriptor, withReply reply: NSAppleEventDescriptor) {
        guard !LaunchSessionState.suppressReopenBurst else { return }
        DispatchQueue.main.async {
            AppModelRef.current?.openMainWindowFromExternalLaunch()
        }
    }

    private static func isDefaultLaunch(_ notification: Notification) -> Bool {
        guard let value = notification.userInfo?[NSApplication.launchIsDefaultUserInfoKey] else { return true }
        if let number = value as? NSNumber { return number.boolValue }
        if let flag = value as? Bool { return flag }
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    /// An older copy (e.g. a stale build) would also receive the global shortcut and,
    /// lacking the current Screen Recording grant, show the permission alert.
    private func terminateOtherInstances() {
        // XCTest launches extra hosts with this bundle id. Killing them fails a random test in 0s.
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil { return }
        guard let bundleID = Bundle.main.bundleIdentifier else { return }
        let ownPID = ProcessInfo.processInfo.processIdentifier
        NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            .filter { $0.processIdentifier != ownPID }
            .forEach { $0.terminate() }
    }

    // MARK: - Menu bar icon

    private func installStatusItem() {
        let autosaveName = "ScreenTextStatusItem"
        // New icons are added at the far left of the extras, which on notched displays is
        // often hidden behind the notch. Until the user drags it, keep it near the right.
        let positionKey = "NSStatusItem Preferred Position \(autosaveName)"
        if UserDefaults.standard.object(forKey: positionKey) == nil {
            UserDefaults.standard.set(120, forKey: positionKey)
        }

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.autosaveName = autosaveName
        if let button = item.button {
            if let image = NSImage(named: "MenuBarIcon") {
                image.isTemplate = true
                image.size = NSSize(width: 18, height: 18)
                button.image = image
            }
            button.toolTip = "Screen Text — copy text from screen"
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        statusItem = item
    }

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        guard let appModel = AppModelRef.current else { return }
            MenuBarPopoverController.shared.toggle(from: sender, appModel: appModel)
    }
}
