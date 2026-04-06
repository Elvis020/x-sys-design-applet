import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    static weak var shared: AppDelegate?

    private var hotKeyManager: HotKeyManager?
    private var quickCapturePanelController: QuickCapturePanelController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        Self.shared = self
        quickCapturePanelController = QuickCapturePanelController(appModel: .shared)
        hotKeyManager = HotKeyManager { [weak self] in
            self?.toggleQuickCapture()
        }
        hotKeyManager?.registerDefaultHotKey()
    }

    func applicationWillTerminate(_ notification: Notification) {
        hotKeyManager?.unregister()
    }

    func toggleQuickCapture() {
        let isShowing = quickCapturePanelController?.isVisible == true
        if !isShowing {
            NSApp.activate(ignoringOtherApps: true)
            Task { await AppModel.shared.prepareQuickCapture() }
        }
        quickCapturePanelController?.toggle()
    }
}
