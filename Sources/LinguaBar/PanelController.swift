import SwiftUI
import Carbon.HIToolbox

private final class KeyPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

@MainActor
final class PanelController {
    let model = Translator()
    let window: NSPanel = KeyPanel(contentRect: .zero, styleMask: [.borderless, .fullSizeContentView],
                                   backing: .buffered, defer: false)
    private weak var anchor: NSWindow?

    init() {
        window.isReleasedWhenClosed = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.level = .floating
        window.hidesOnDeactivate = false
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        let host = NSHostingView(rootView: PanelView(model: model) { [weak self] in self?.position() })
        host.sizingOptions = []
        window.contentView = host
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, event.window === self.window else { return event }
            return self.handle(event) ? nil : event
        }
    }

    private func handle(_ event: NSEvent) -> Bool {
        if event.keyCode == kVK_Escape {
            if model.settings { model.settings = false } else { hide() }
            return true
        }
        let flags = event.modifierFlags.intersection([.command, .option, .shift, .control])
        if flags == [.command, .shift], event.keyCode == kVK_ANSI_V, !model.settings {
            model.scanClipboard()
            return true
        }
        guard flags == .command else { return false }
        switch Int(event.keyCode) {
        case kVK_ANSI_W: hide()
        case kVK_ANSI_Q: NSApp.terminate(nil)
        case kVK_ANSI_Comma: model.settings.toggle()
        case kVK_ANSI_A: return NSApp.sendAction(#selector(NSText.selectAll(_:)), to: nil, from: nil)
        case kVK_ANSI_C: return NSApp.sendAction(#selector(NSText.copy(_:)), to: nil, from: nil)
        case kVK_ANSI_V: return NSApp.sendAction(#selector(NSText.paste(_:)), to: nil, from: nil)
        case kVK_ANSI_X: return NSApp.sendAction(#selector(NSText.cut(_:)), to: nil, from: nil)
        default:
            guard !model.settings else { return false }
            switch Int(event.keyCode) {
            case kVK_ANSI_L: model.focusRequest += 1
            case kVK_ANSI_K: model.edit("")
            case kVK_ANSI_R: model.swap()
            case kVK_Return: model.output.isEmpty ? model.translate() : model.copy()
            default: return false
            }
        }
        return true
    }

    func position() {
        guard let screen = anchor?.screen ?? NSScreen.main else { return }
        let area = screen.visibleFrame
        let wide = UserDefaults.standard.bool(forKey: "widePanel")
        let width: CGFloat = wide ? 436 : 344
        let height: CGFloat = model.settings ? 390 : (wide ? 314 : 224)
        let midpoint = anchor?.frame.midX ?? area.maxX
        let center = (area.minX + 40...area.maxX).contains(midpoint) ? midpoint : area.maxX
        let x = min(max(area.minX + 8, center - width / 2), area.maxX - width - 8)
        window.setFrame(NSRect(x: x.rounded(), y: area.maxY - height - 6, width: width, height: height), display: true)
        window.invalidateShadow()
    }

    func show(at anchor: NSWindow?, settings: Bool = false, paste: Bool = false) {
        self.anchor = anchor
        model.settings = settings
        position()
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        if !settings {
            model.focusRequest += 1
            if paste || (model.input.isEmpty && UserDefaults.standard.bool(forKey: "pasteClipboardOnOpen")) {
                model.paste()
            }
        }
    }

    func hide() {
        window.orderOut(nil)
    }
}
