import Foundation

enum CapturePhase: Equatable {
    case idle
    case selectingRegion
    case recognizingText
}

enum CaptureBusyMessaging {
    static func notificationBody(for phase: CapturePhase) -> String? {
        switch phase {
        case .idle:
            return nil
        case .selectingRegion:
            return "Finish your selection, press Esc to cancel, or use Cancel in the Screen Text window."
        case .recognizingText:
            return "Text recognition is still running. Use Cancel in the Screen Text window to try again."
        }
    }

    static func statusTitle(for phase: CapturePhase) -> String {
        switch phase {
        case .idle:
            return ""
        case .selectingRegion:
            return "Selecting region…"
        case .recognizingText:
            return "Reading text…"
        }
    }

    static func statusSubtitle(for phase: CapturePhase) -> String? {
        switch phase {
        case .recognizingText:
            return "First capture can take a little longer. Cancel anytime."
        case .selectingRegion:
            return "Drag over text, or press Esc."
        case .idle:
            return nil
        }
    }
}