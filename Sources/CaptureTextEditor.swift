import AppKit
import SwiftUI

struct CaptureTextEditor: NSViewRepresentable {
    @Binding var text: String

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.scrollerStyle = .overlay
        scrollView.scrollerKnobStyle = .light

        let textView = SmoothCaretTextView()
        textView.delegate = context.coordinator
        textView.isRichText = false
        textView.importsGraphics = false
        textView.allowsUndo = true
        textView.drawsBackground = false
        textView.textContainerInset = NSSize(width: 0, height: 8)
        textView.font = NSFont(name: "Barlow-Regular", size: 22)
            ?? NSFont(name: "Barlow", size: 22)
            ?? NSFont.systemFont(ofSize: 22, weight: .regular)
        textView.textColor = NSColor(white: 0.92, alpha: 1)
        textView.insertionPointColor = NSColor(white: 1.0, alpha: 0.8)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.textContainer?.widthTracksTextView = true
        textView.textContainer?.lineFragmentPadding = 0
        textView.textContainer?.containerSize = NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude)
        textView.string = text

        scrollView.documentView = textView
        scrollView.verticalScroller?.controlSize = .mini
        scrollView.verticalScroller?.alphaValue = 0.75
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? NSTextView else { return }
        if textView.string != text {
            textView.string = text
        }
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        @Binding private var text: String

        init(text: Binding<String>) {
            _text = text
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            text = textView.string
        }
    }
}

private final class SmoothCaretTextView: NSTextView {
    override func drawInsertionPoint(in rect: NSRect, color: NSColor, turnedOn flag: Bool) {
        guard flag else { return }

        let capHeight = font?.capHeight ?? rect.height * 0.55
        let caretHeight: CGFloat = min(15, max(10, capHeight + 1))
        let y = rect.origin.y + (rect.height - caretHeight) / 2
        let softRect = NSRect(x: rect.origin.x, y: y, width: 1.8, height: caretHeight)
        color.setFill()
        NSBezierPath(roundedRect: softRect, xRadius: 1.0, yRadius: 1.0).fill()
    }
}
