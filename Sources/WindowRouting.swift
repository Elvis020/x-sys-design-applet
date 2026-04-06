import SwiftUI

private struct WindowRoutingModifier: ViewModifier {
    @ObservedObject var windowRouter: WindowRouter
    let openWindow: OpenWindowAction

    func body(content: Content) -> some View {
        content
            .onReceive(windowRouter.$requestedWindowID.compactMap { $0 }.removeDuplicates()) { id in
                openWindow(id: id)
                windowRouter.requestedWindowID = nil
            }
            .onReceive(NotificationCenter.default.publisher(for: .showQuickCapture)) { _ in
                windowRouter.open("capture")
            }
    }
}

extension View {
    func windowRouting(windowRouter: WindowRouter, openWindow: OpenWindowAction) -> some View {
        modifier(WindowRoutingModifier(windowRouter: windowRouter, openWindow: openWindow))
    }
}
