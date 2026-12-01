import AppKit
import SwiftUI

/// Builds auxiliary windows once and reuses them. The Dock icon is shown while one is open
/// and removed again when the last one closes, so Screen Text stays a menu bar app.
@MainActor
final class AuxiliaryWindowPresenter: NSObject, NSWindowDelegate {
    static let shared = AuxiliaryWindowPresenter()

    private override init() {}

    func makeWindow<Content: View>(
        title: String,
        size: NSSize,
        resizable: Bool = true,
        @ViewBuilder content: () -> Content
    ) -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: content()))
        window.title = title
        window.styleMask = resizable
            ? [.titled, .closable, .miniaturizable, .resizable]
            : [.titled, .closable, .miniaturizable]
        window.setContentSize(size)
        window.isReleasedWhenClosed = false
        window.isRestorable = false
        window.delegate = self
        window.center()
        return window
    }

    func show(_ window: NSWindow) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
        DispatchQueue.main.async {
            guard window.isVisible else { return }
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
        }
    }

    func windowWillClose(_ notification: Notification) {
        DispatchQueue.main.async {
            MenuBarLaunchSupport.syncActivationPolicy()
        }
    }
}

@MainActor
final class FeatureWindowController {
    static let shared = FeatureWindowController()

    private var previewWindow: NSWindow?

    private init() {}

    func showPreview(appModel: AppModel) {
        appModel.previewDraftText = appModel.lastExtractedText
        let window = previewWindow ?? AuxiliaryWindowPresenter.shared.makeWindow(
            title: "Last Extraction",
            size: NSSize(width: 480, height: 320)
        ) {
            PreviewWindow(appModel: appModel) { [weak self] in
                self?.closePreview()
            }
            .frame(minWidth: 420, minHeight: 280)
        }
        previewWindow = window
        AuxiliaryWindowPresenter.shared.show(window)
    }

    func closePreview() {
        previewWindow?.close()
    }
}
