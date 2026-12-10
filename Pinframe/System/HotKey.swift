import Carbon.HIToolbox

/// 全局快捷键（Carbon 热键，不需要任何权限）。注册失败时 init 返回 nil。
///
/// 每个实例在应用事件目标上装一个处理器，而 Carbon 会把所有热键事件交给每个处理器，
/// 所以处理器要读出事件里的热键 ID，只响应自己的那个。
final class HotKey {
    private static let signature = OSType(0x504E_4652) // 'PNFR'

    private let id: UInt32
    private let handler: () -> Void
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?

    /// keyCode 用 kVK_* 常量，modifiers 用 cmdKey、optionKey 等的组合（0 表示不带修饰键）。
    /// id 在定影里不能重复。
    init?(keyCode: UInt32, modifiers: UInt32, id: UInt32, handler: @escaping () -> Void) {
        self.id = id
        self.handler = handler
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let installed = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData in
                guard let event, let userData else { return OSStatus(eventNotHandledErr) }
                return Unmanaged<HotKey>.fromOpaque(userData).takeUnretainedValue().handle(event)
            },
            1, &spec, Unmanaged.passUnretained(self).toOpaque(), &eventHandlerRef
        )
        guard installed == noErr else { return nil }

        let hotKeyID = EventHotKeyID(signature: Self.signature, id: id)
        let registered = RegisterEventHotKey(keyCode, modifiers, hotKeyID, GetApplicationEventTarget(), 0, &hotKeyRef)
        guard registered == noErr else { return nil } // deinit 会移除已装好的处理器
    }

    private func handle(_ event: EventRef) -> OSStatus {
        var pressed = EventHotKeyID()
        let status = GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                                       nil, MemoryLayout<EventHotKeyID>.size, nil, &pressed)
        guard status == noErr, pressed.signature == Self.signature, pressed.id == id else {
            return OSStatus(eventNotHandledErr)
        }
        handler()
        return noErr
    }

    deinit {
        if let hotKeyRef { UnregisterEventHotKey(hotKeyRef) }
        if let eventHandlerRef { RemoveEventHandler(eventHandlerRef) }
    }
}
