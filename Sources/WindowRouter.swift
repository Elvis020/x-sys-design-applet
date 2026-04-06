import Foundation

@MainActor
final class WindowRouter: ObservableObject {
    @Published var requestedWindowID: String?

    func open(_ id: String) {
        requestedWindowID = id
    }
}

extension Notification.Name {
    static let showQuickCapture = Notification.Name("showQuickCapture")
}
