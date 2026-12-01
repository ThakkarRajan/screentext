import SwiftUI

enum ScreentextDesign {
    static let cornerRadius: CGFloat = 12
    static let popoverWidth: CGFloat = 360
    // Emerald: reads “extract/copy” without utility blue; keep glyphs dark in UI (white-on-green fails on light chrome).
    static let accent = Color(red: 0.086, green: 0.639, blue: 0.290) // #16A34A
    static let accentSecondary = Color(red: 0.024, green: 0.373, blue: 0.275) // #065F46

    static var brandGradient: LinearGradient {
        LinearGradient(
            colors: [Color(red: 0.204, green: 0.827, blue: 0.600), accentSecondary],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

}

struct ScreentextCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(14)
            .background(.background.opacity(0.65), in: RoundedRectangle(cornerRadius: ScreentextDesign.cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: ScreentextDesign.cornerRadius)
                    .strokeBorder(.quaternary.opacity(0.6), lineWidth: 1)
            )
    }
}

extension View {
    func screentextCard() -> some View {
        modifier(ScreentextCardModifier())
    }
}

struct CaptureInProgressBanner: View {
    let phase: CapturePhase
    var onCancel: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ProgressView()
                .controlSize(.small)
            VStack(alignment: .leading, spacing: 2) {
                Text(CaptureBusyMessaging.statusTitle(for: phase))
                    .font(.callout.weight(.medium))
                if let subtitle = CaptureBusyMessaging.statusSubtitle(for: phase) {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
            Button("Cancel", action: onCancel)
                .keyboardShortcut(.cancelAction)
        }
    }
}

struct SourceBadge: View {
    let source: OCRHistoryEntry.Source

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: source == .captured ? "viewfinder" : "doc.on.doc")
            Text(source == .captured ? "Captured" : "Copied")
        }
        .font(.caption2.weight(.semibold))
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(
            source == .captured
                ? AnyShapeStyle(ScreentextDesign.brandGradient.opacity(0.85))
                : AnyShapeStyle(Color.secondary.opacity(0.15))
        )
        .foregroundStyle(source == .captured ? Color.white : Color.primary)
        .clipShape(Capsule())
    }
}

struct StepNumberBadge: View {
    let number: Int

    var body: some View {
        Text("\(number)")
            .font(.caption.weight(.bold))
            .foregroundStyle(.white)
            .frame(width: 24, height: 24)
            .background(ScreentextDesign.brandGradient, in: Circle())
    }
}

struct HoverRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        HoverRowLabel(configuration: configuration)
    }

    private struct HoverRowLabel: View {
        let configuration: Configuration
        @State private var hovered = false

        var body: some View {
            configuration.label
                .background(rowBackground(isPressed: configuration.isPressed))
                .onHover { hovered = $0 }
        }

        @ViewBuilder
        private func rowBackground(isPressed: Bool) -> some View {
            let active = isPressed || hovered
            RoundedRectangle(cornerRadius: 8)
                .fill(active ? Color.primary.opacity(0.08) : Color.clear)
                .padding(.horizontal, 6)
        }
    }
}

struct WelcomeProgressBar: View {
    let page: Int
    let pageCount: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<pageCount, id: \.self) { index in
                Capsule()
                    .fill(index <= page ? ScreentextDesign.accent.opacity(0.95) : Color.secondary.opacity(0.18))
                    .frame(height: 4)
            }
        }
    }
}
