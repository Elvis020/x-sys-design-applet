import SwiftUI

struct MenuBarRootView: View {
    @EnvironmentObject private var appModel: AppModel
    @EnvironmentObject private var launchAtLogin: LaunchAtLoginManager
    @EnvironmentObject private var windowRouter: WindowRouter
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider().opacity(0.35)
            actions
            Divider().opacity(0.35)
            footer
        }
        .background(Color.dsBg)
        .windowRouting(windowRouter: windowRouter, openWindow: openWindow)
    }

    // MARK: – Header
    private var header: some View {
        HStack(alignment: .center) {
            Text("x · learn")
                .font(.dsLabel)
                .foregroundStyle(Color.dsAccent)
            Spacer()
            if appModel.pendingReviewCount > 0 {
                Text("\(appModel.pendingReviewCount) due")
                    .font(.dsCaption)
                    .foregroundStyle(Color.black.opacity(0.85))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.dsAccent)
                    .clipShape(Capsule())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
    }

    // MARK: – Actions
    private var actions: some View {
        VStack(alignment: .leading, spacing: 1) {
            HoverRow {
                AppDelegate.shared?.showQuickCapture()
            } content: {
                menuLabel("capture", icon: "plus")
            }

            HoverRow {
                openWindow(id: "review")
            } content: {
                menuLabel("review cards", icon: "rectangle.stack")
            }

            HoverRow {
                openWindow(id: "inbox")
            } content: {
                menuLabel("inbox", icon: "tray")
            }
        }
        .padding(.vertical, 5)
    }

    // MARK: – Footer
    private var footer: some View {
        VStack(alignment: .leading, spacing: 1) {
            Toggle(isOn: Binding(
                get: { launchAtLogin.isEnabled },
                set: { launchAtLogin.setEnabled($0) }
            )) {
                Text("launch at login")
                    .font(.dsCaption)
                    .foregroundStyle(Color.dsSecondary)
            }
            .toggleStyle(.switch)
            .controlSize(.mini)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)

            if let err = launchAtLogin.lastError {
                Text(err)
                    .font(.dsCaption)
                    .foregroundStyle(Color.dsError)
                    .padding(.horizontal, 16)
            }

            HoverRow {
                NSApplication.shared.terminate(nil)
            } content: {
                menuLabel("quit", icon: "power")
            }

            HoverRow {
                AppDelegate.shared?.rebuildAndRestartDev()
            } content: {
                menuLabel("rebuild + restart", icon: "arrow.triangle.2.circlepath")
            }
        }
        .padding(.vertical, 5)
    }

    // MARK: – Label helper
    private func menuLabel(_ title: String, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 11))
                .foregroundStyle(Color.dsSecondary)
                .frame(width: 14)
            Text(title)
                .font(.dsCaption)
                .foregroundStyle(Color.dsPrimary)
            Spacer()
        }
    }
}
