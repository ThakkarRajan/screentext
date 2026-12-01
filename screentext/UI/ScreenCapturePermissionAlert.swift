import AppKit

/// App-level alert (not tied to the menu bar panel) so it also appears for ⌘⇧2 captures.
@MainActor
enum ScreenCapturePermissionAlert {
    static func present() {
        NSApp.activate(ignoringOtherApps: true)

        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Allow Screen Recording"
        alert.informativeText = """
        Screen Text needs Screen Recording to read the region you select. Text is recognized \
        on your Mac and never uploaded.

        Turn on Screen Text in System Settings → Privacy & Security → Screen Recording. \
        If it is already on, quit and reopen Screen Text.
        """
        alert.addButton(withTitle: "Open System Settings")
        alert.addButton(withTitle: "Quit & Reopen")
        alert.addButton(withTitle: "Cancel")

        switch alert.runModal() {
        case .alertFirstButtonReturn:
            ScreenCaptureAccess.openSystemSettings()
        case .alertSecondButtonReturn:
            ScreenCaptureAccess.relaunchApp()
        default:
            break
        }
    }
}
