import Foundation
import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    static let captureText = Self("captureText", default: .init(.two, modifiers: [.command, .shift]))
}

@MainActor
final class ShortcutManager {
    static let shared = ShortcutManager()
    private weak var appModel: AppModel?

    private init() {}

    /// Current capture shortcut for UI copy, e.g. "⇧⌘2".
    static var displayString: String {
        KeyboardShortcuts.getShortcut(for: .captureText)?.description ?? "No shortcut"
    }

    static var defaultDisplayString: String {
        KeyboardShortcuts.Name.captureText.defaultShortcut?.description ?? "No shortcut"
    }

    static func resetToDefault() {
        KeyboardShortcuts.reset(.captureText)
    }

    func configure(appModel: AppModel) {
        self.appModel = appModel
        migrateToCommandShift2IfNeeded()
        KeyboardShortcuts.enable(.captureText)
        KeyboardShortcuts.onKeyUp(for: .captureText) { [weak appModel] in
            Task { @MainActor in
                appModel?.beginCaptureFromShortcut()
            }
        }
    }

    private func migrateToCommandShift2IfNeeded() {
        let migrationKey = "captureShortcutMigratedToCommandShift2_v1"
        guard !UserDefaults.standard.bool(forKey: migrationKey) else { return }

        let previousDefault = KeyboardShortcuts.Shortcut(.t, modifiers: [.command, .shift])
        let target = KeyboardShortcuts.Shortcut(.two, modifiers: [.command, .shift])
        if KeyboardShortcuts.getShortcut(for: .captureText) == previousDefault {
            KeyboardShortcuts.setShortcut(target, for: .captureText)
        }
        UserDefaults.standard.set(true, forKey: migrationKey)
    }
}
