import SwiftUI

@main
struct XLearningLoopMacApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var appModel = AppModel.shared
    @StateObject private var launchAtLogin = LaunchAtLoginManager.shared
    @StateObject private var windowRouter = WindowRouter()

    var body: some Scene {
        MenuBarExtra("X Learning Loop", systemImage: appModel.pendingReviewCount > 0 ? "brain.head.profile.fill" : "brain.head.profile") {
            MenuBarRootView()
                .environmentObject(appModel)
                .environmentObject(launchAtLogin)
                .environmentObject(windowRouter)
                .frame(width: 380)
        }
        .menuBarExtraStyle(.window)

        Window("Inbox", id: "inbox") {
            InboxView()
                .environmentObject(appModel)
                .environmentObject(launchAtLogin)
                .environmentObject(windowRouter)
                .frame(minWidth: 760, minHeight: 520)
        }

        Window("Today's Review", id: "review") {
            ReviewView()
                .environmentObject(appModel)
                .environmentObject(launchAtLogin)
                .environmentObject(windowRouter)
                .frame(minWidth: 720, minHeight: 520)
        }
    }
}
