import AppKit
import Carbon

final class HotKeyManager {
    private var hotKeyRefs: [EventHotKeyRef] = []
    private var eventHandler: EventHandlerRef?
    private let primaryHotKeyID = EventHotKeyID(signature: OSType(0x584C4C50), id: 1)
    private let secondaryHotKeyID = EventHotKeyID(signature: OSType(0x584C4C50), id: 2)
    private let onTrigger: () -> Void
    private static let handler: EventHandlerUPP = { _, event, userData in
        guard let event else { return noErr }
        var hotKeyID = EventHotKeyID()
        let status = GetEventParameter(
            event,
            EventParamName(kEventParamDirectObject),
            EventParamType(typeEventHotKeyID),
            nil,
            MemoryLayout<EventHotKeyID>.size,
            nil,
            &hotKeyID
        )
        guard status == noErr, hotKeyID.signature == OSType(0x584C4C50), (hotKeyID.id == 1 || hotKeyID.id == 2) else {
            return noErr
        }

        DispatchQueue.main.async {
            NotificationCenter.default.post(name: .showQuickCapture, object: nil)
        }
        return noErr
    }

    init(onTrigger: @escaping () -> Void) {
        self.onTrigger = onTrigger
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleQuickCaptureNotification),
            name: .showQuickCapture,
            object: nil
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    func registerDefaultHotKey() {
        unregister()

        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let installStatus = InstallEventHandler(
            GetEventDispatcherTarget(),
            Self.handler,
            1,
            &eventType,
            nil,
            &eventHandler
        )

        guard installStatus == noErr else {
            NSLog("Failed to install hotkey handler: \(installStatus)")
            return
        }

        var primaryRef: EventHotKeyRef?
        let primaryStatus = RegisterEventHotKey(
            UInt32(kVK_ANSI_X),
            UInt32(cmdKey | shiftKey),
            primaryHotKeyID,
            GetEventDispatcherTarget(),
            0,
            &primaryRef
        )

        if primaryStatus == noErr, let primaryRef {
            hotKeyRefs.append(primaryRef)
        } else {
            NSLog("Failed to register Cmd+Shift+X hotkey: \(primaryStatus)")
        }

        var secondaryRef: EventHotKeyRef?
        let secondaryStatus = RegisterEventHotKey(
            UInt32(kVK_ANSI_X),
            UInt32(cmdKey | optionKey),
            secondaryHotKeyID,
            GetEventDispatcherTarget(),
            0,
            &secondaryRef
        )

        if secondaryStatus == noErr, let secondaryRef {
            hotKeyRefs.append(secondaryRef)
        } else {
            NSLog("Failed to register Cmd+Option+X hotkey: \(secondaryStatus)")
        }
    }

    func unregister() {
        for hotKeyRef in hotKeyRefs {
            UnregisterEventHotKey(hotKeyRef)
        }
        hotKeyRefs.removeAll()
        if let eventHandler {
            RemoveEventHandler(eventHandler)
            self.eventHandler = nil
        }
    }

    @objc
    private func handleQuickCaptureNotification() {
        onTrigger()
    }
}
