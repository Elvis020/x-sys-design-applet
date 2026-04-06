import AppKit
import SwiftUI

@MainActor
final class QuickCapturePanelController {
    private let panel: NSPanel
    private let baseWidth: CGFloat = 432
    private let edgePadding: CGFloat = 18

    init(appModel: AppModel) {
        let contentView = QuickCaptureWindowView()
            .environmentObject(appModel)
            .frame(width: baseWidth)

        let hostingController = NSHostingController(rootView: contentView)

        let initialSize = Self.targetSizeForScreen(baseWidth: baseWidth, edgePadding: edgePadding)
        panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: initialSize),
            styleMask: [.titled, .closable, .utilityWindow],
            backing: .buffered,
            defer: false
        )
        panel.title = "Quick Capture"
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.setContentSize(initialSize)
        panel.minSize = NSSize(width: baseWidth, height: 420)
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.contentViewController = hostingController
        setPanelFrame(animated: false)
    }

    private var _isShown = false
    var isVisible: Bool { _isShown }

    func toggle() {
        if _isShown {
            panel.orderOut(nil)
            _isShown = false
        } else {
            show()
        }
    }

    func show() {
        setPanelFrame(animated: false)
        panel.orderFrontRegardless()
        panel.makeKeyAndOrderFront(nil)
        _isShown = true
    }

    private func setPanelFrame(animated: Bool) {
        let targetSize = Self.targetSizeForScreen(baseWidth: baseWidth, edgePadding: edgePadding)
        panel.minSize = NSSize(width: baseWidth, height: 420)
        let frame = anchoredFrame(for: targetSize)
        panel.setFrame(frame, display: true, animate: animated)
    }

    private func anchoredFrame(for size: NSSize) -> NSRect {
        guard let screen = Self.activeScreen() else {
            return NSRect(origin: .zero, size: size)
        }
        let visible = screen.visibleFrame
        let x = visible.maxX - size.width - edgePadding
        let y = visible.minY + edgePadding
        return NSRect(origin: NSPoint(x: x, y: y), size: size)
    }

    private static func targetSizeForScreen(baseWidth: CGFloat, edgePadding: CGFloat) -> NSSize {
        guard let screen = activeScreen() else {
            return NSSize(width: baseWidth, height: 528)
        }
        let visible = screen.visibleFrame
        let targetHeight = max(420, visible.height - (edgePadding * 2))
        return NSSize(width: baseWidth, height: targetHeight)
    }

    private static func activeScreen() -> NSScreen? {
        let mouseLocation = NSEvent.mouseLocation
        if let screenAtMouse = NSScreen.screens.first(where: { $0.frame.contains(mouseLocation) }) {
            return screenAtMouse
        }
        return NSScreen.main ?? NSScreen.screens.first
    }
}
