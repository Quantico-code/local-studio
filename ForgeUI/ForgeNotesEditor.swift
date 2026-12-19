import AppKit
import SwiftUI

#if canImport(LocalStudioCore)
import LocalStudioCore
#endif

/// A notes field that follows the studio theme. SwiftUI's TextEditor keeps the
/// system appearance for its AppKit text view on macOS 12, which leaves a light
/// box inside a dark page; this wrapper draws the text view with the page tokens.
struct ForgeNotesEditor: NSViewRepresentable {
    @Binding var text: String
    let theme: Theme

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 420, height: 110))
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.borderType = .noBorder
        scroll.focusRingType = .none

        let textView = NSTextView(frame: NSRect(x: 0, y: 0, width: 420, height: 110))
        textView.isRichText = false
        textView.allowsUndo = true
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isAutomaticSpellingCorrectionEnabled = false
        textView.drawsBackground = false
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.textContainerInset = NSSize(width: 6, height: 5)
        textView.textContainer?.lineFragmentPadding = 0
        textView.textContainer?.widthTracksTextView = true
        textView.textContainer?.containerSize = NSSize(width: 420, height: CGFloat.greatestFiniteMagnitude)
        textView.minSize = NSSize(width: 0, height: 0)
        textView.maxSize = NSSize(width: .greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.focusRingType = .none
        textView.string = text
        textView.delegate = context.coordinator

        scroll.documentView = textView
        applyTheme(to: textView, in: scroll)
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        context.coordinator.text = $text
        guard let textView = scroll.documentView as? NSTextView else { return }
        if textView.string != text {
            textView.string = text
        }
        applyTheme(to: textView, in: scroll)
    }

    private func applyTheme(to textView: NSTextView, in scroll: NSScrollView) {
        let appearance = NSAppearance(named: theme.isDark ? .darkAqua : .aqua)
        if scroll.appearance?.name != appearance?.name {
            scroll.appearance = appearance
            textView.appearance = appearance
        }
        let font = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
        if textView.font != font { textView.font = font }
        let textColor = NSColor(theme.textPrimary)
        if textView.textColor != textColor { textView.textColor = textColor }
        let accent = NSColor(theme.accent)
        if textView.insertionPointColor != accent { textView.insertionPointColor = accent }
        let selected = NSColor(theme.selectedBackground)
        if (textView.selectedTextAttributes[.backgroundColor] as? NSColor) != selected {
            textView.selectedTextAttributes = [.backgroundColor: selected]
        }
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var text: Binding<String>

        init(text: Binding<String>) {
            self.text = text
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            if text.wrappedValue != textView.string {
                text.wrappedValue = textView.string
            }
        }
    }
}
