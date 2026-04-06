import AppKit
import Foundation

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

    func showQuickCapture() {
        NSApp.activate(ignoringOtherApps: true)
        Task { await AppModel.shared.prepareQuickCapture() }
        quickCapturePanelController?.show()
    }

    func rebuildAndRestartDev() {
        let cwd = FileManager.default.currentDirectoryPath
            .replacingOccurrences(of: "'", with: "'\\''")

        let command = """
        cd '\(cwd)' && \
        (pkill -f "uvicorn x_learning_loop.main:get_app" || true) && \
        (killall XLearningLoopMac || true) && \
        nohup make run-api >/tmp/xlearning-api.log 2>&1 & \
        sleep 1 && \
        nohup env XLEARNING_API_BASE_URL=http://127.0.0.1:8000 swift run >/tmp/xlearning-mac.log 2>&1 &
        """

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = ["-lc", command]
        try? process.run()
        NSApp.terminate(nil)
    }
}
