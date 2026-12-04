import AppKit
import SwiftUI

/// One source of truth for the composer's text geometry. The field applies these
/// values and reports its laid-out height; ChatView only supplies the frame, so a
/// font, inset or cap change never has to be mirrored in a bounding-rect guess.
enum ComposerMetrics {
    static let font = NSFont.systemFont(ofSize: 13)
    static let textInset = NSSize(width: 2, height: 5)
    /// Text-area height, before the field's own 8 pt padding.
    static let minTextHeight: CGFloat = 38
    static let maxTextHeight: CGFloat = 96
    static let outerPadding: CGFloat = 8
    /// The placeholder sits on the same inset as the first line of text.
    static var placeholderPadding: EdgeInsets {
        EdgeInsets(top: textInset.height, leading: textInset.width, bottom: textInset.height, trailing: textInset.width)
    }
}

/// A real NSTextView so the composer has a transparent background, themed text
/// colour and a themed caret on macOS 12 (SwiftUI's TextEditor paints its own
/// opaque background there). It measures its own wrapped height and reports it,
/// so ChatView never has to re-derive the layout.
struct ComposerField: NSViewRepresentable {
    @Binding var text: String
    @Binding var height: CGFloat
    let theme: Theme

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = ComposerScrollView()
        scroll.drawsBackground = false
        // The SwiftUI frame caps the field; inside it the text scrolls. Overlay
        // scrollers stay hidden until the pointer or wheel is over the field.
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.scrollerStyle = .overlay
        scroll.borderType = .noBorder
        scroll.contentView.drawsBackground = false

        let textView = NSTextView(
            frame: NSRect(x: 0, y: 0, width: 200, height: ComposerMetrics.minTextHeight)
        )
        textView.delegate = context.coordinator
        textView.isRichText = false
        textView.drawsBackground = false
        textView.textContainerInset = ComposerMetrics.textInset
        textView.font = ComposerMetrics.font
        textView.textColor = NSColor(theme.textPrimary)
        textView.insertionPointColor = NSColor(theme.accent)
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.minSize = NSSize(width: 0, height: ComposerMetrics.minTextHeight)
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.textContainer?.widthTracksTextView = true
        textView.textContainer?.lineFragmentPadding = 0
        textView.textContainer?.containerSize = NSSize(
            width: 0,
            height: CGFloat.greatestFiniteMagnitude
        )
        scroll.documentView = textView

        context.coordinator.textView = textView
        context.coordinator.reportHeight()
        scroll.onLayout = { [weak coordinator = context.coordinator] in
            coordinator?.reportHeight()
        }
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let textView = scroll.documentView as? NSTextView else { return }
        // Never replace text during IME composition: the marked string lives in
        // the text view and assigning `string` would drop it.
        if textView.string != text, !textView.hasMarkedText() {
            textView.string = text
        }
        textView.font = ComposerMetrics.font
        textView.textColor = NSColor(theme.textPrimary)
        textView.insertionPointColor = NSColor(theme.accent)
        textView.selectedTextAttributes = [
            .backgroundColor: NSColor(theme.selectedBackground),
            .foregroundColor: NSColor(theme.textPrimary)
        ]
        context.coordinator.reportHeight()
    }

    /// `layout()` fires on width changes as well as on window resize, so the
    /// reported height always reflects the current wrap.
    final class ComposerScrollView: NSScrollView {
        var onLayout: (() -> Void)?

        override func layout() {
            super.layout()
            if let textView = documentView as? NSTextView, contentSize.width > 1 {
                if abs(textView.frame.width - contentSize.width) > 0.5 {
                    textView.frame.size.width = contentSize.width
                }
            }
            onLayout?()
        }
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        private let parent: ComposerField
        weak var textView: NSTextView?

        init(_ parent: ComposerField) {
            self.parent = parent
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            parent.text = textView.string
            reportHeight()
        }

        /// The used height of the laid-out text plus the container insets, capped
        /// to the field's range. State is written asynchronously so a layout pass
        /// never mutates SwiftUI state mid-update.
        func reportHeight() {
            guard let textView,
                  let container = textView.textContainer,
                  let layout = textView.layoutManager,
                  textView.bounds.width > 1 else { return }
            layout.ensureLayout(for: container)
            let used = layout.usedRect(for: container).height + ComposerMetrics.textInset.height * 2
            let clamped = min(max(ceil(used), ComposerMetrics.minTextHeight), ComposerMetrics.maxTextHeight)
            guard abs(parent.height - clamped) > 0.5 else { return }
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                if abs(self.parent.height - clamped) > 0.5 {
                    self.parent.height = clamped
                }
            }
        }
    }
}
