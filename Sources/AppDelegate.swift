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
            self?.showQuickCapture()
        }
        hotKeyManager?.registerDefaultHotKey()
    }

    func applicationWillTerminate(_ notification: Notification) {
        hotKeyManager?.unregister()
    }

    func showQuickCapture() {
        NSApp.activate(ignoringOtherApps: true)
        quickCapturePanelController?.show()
        Task {
            await AppModel.shared.prepareQuickCapture()
        }
    }
}
