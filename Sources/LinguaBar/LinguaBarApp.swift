import AppKit
import Carbon.HIToolbox
import Foundation

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let panel = PanelController()
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSLog("LinguaBar: applicationDidFinishLaunching")
        configureStatusItem()
        registerHotKey()
        if UserDefaults.standard.bool(forKey: "showOnLaunch") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
                self?.showTranslator()
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
        }
        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
        }
    }

    func applicationDidResignActive(_ notification: Notification) {
        if UserDefaults.standard.bool(forKey: "autoHide") && !panel.model.pinned {
            hideTranslator()
        }
    }

    private func configureStatusItem() {
        statusItem.autosaveName = "LinguaBar"
        if let button = statusItem.button {
            button.title = ""
            button.image = NSImage(systemSymbolName: "character.bubble", accessibilityDescription: "LinguaBar")
            button.imagePosition = .imageOnly
            button.action = #selector(toggleTranslator)
            button.target = self
            button.toolTip = "LinguaBar Translator"
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            NSLog("LinguaBar: status item configured")
        }
    }

    private func registerHotKey() {
        let hotKeyID = EventHotKeyID(signature: fourCharCode("LNGB"), id: 1)
        let modifiers = UInt32(cmdKey | optionKey)
        let status = RegisterEventHotKey(
            UInt32(kVK_ANSI_T),
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )

        guard status == noErr else {
            NSLog("LinguaBar: failed to register hotkey, status \(status)")
            return
        }

        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData in
                guard let event, let userData else { return noErr }

                var hotKeyID = EventHotKeyID()
                let error = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )

                guard error == noErr, hotKeyID.id == 1 else { return noErr }
                let appDelegate = Unmanaged<AppDelegate>.fromOpaque(userData).takeUnretainedValue()
                DispatchQueue.main.async {
                    appDelegate.toggleTranslator()
                }
                return noErr
            },
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandlerRef
        )
    }

    @objc private func toggleTranslator() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            showStatusMenu()
            return
        }

        if panel.window.isVisible {
            hideTranslator()
        } else {
            showTranslator()
        }
    }

    private func showStatusMenu() {
        let menu = NSMenu()
        let visibilityTitle = panel.window.isVisible ? "Скрыть переводчик" : "Открыть переводчик"
        menu.addItem(NSMenuItem(title: visibilityTitle, action: #selector(toggleTranslatorFromMenu), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Вставить из буфера и перевести", action: #selector(showWithClipboard), keyEquivalent: "v"))
        menu.addItem(NSMenuItem(title: "Настройки...", action: #selector(showSettings), keyEquivalent: ","))
        menu.addItem(NSMenuItem(title: "О LinguaBar", action: #selector(showAbout), keyEquivalent: ""))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Очистить историю", action: #selector(clearHistory), keyEquivalent: ""))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Выйти из LinguaBar", action: #selector(quit), keyEquivalent: "q"))
        menu.items.forEach { $0.target = self }

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func toggleTranslatorFromMenu() {
        if panel.window.isVisible {
            hideTranslator()
        } else {
            showTranslator()
        }
    }

    @objc private func showTranslator() {
        panel.show(at: statusItem.button?.window)
    }

    @objc private func showWithClipboard() {
        panel.show(at: statusItem.button?.window, paste: true)
    }

    @objc private func hideTranslator() {
        panel.hide()
    }

    @objc private func showSettings() {
        panel.show(at: statusItem.button?.window, settings: true)
    }

    @objc private func clearHistory() {
        panel.model.clearHistory()
    }

    @objc private func showAbout() {
        let alert = NSAlert()
        alert.messageText = "LinguaBar"
        alert.informativeText = "Версия 1.1\nПереводчик в строке меню macOS.\n\nИстория и кеш хранятся на Mac. Для онлайн-перевода текст отправляется в MyMemory."
        alert.icon = NSApp.applicationIconImage
        alert.addButton(withTitle: "Готово")
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

}

private func fourCharCode(_ string: String) -> OSType {
    var result: OSType = 0
    for scalar in string.unicodeScalars.prefix(4) {
        result = (result << 8) + OSType(scalar.value)
    }
    return result
}

@main
private enum LinguaBarApp {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        UserDefaults.standard.register(defaults: [
            "showOnLaunch": true, "autoHide": true, "autoTranslate": true,
            "keepHistory": true, "smartDirection": true
        ])
        let appDelegate = AppDelegate()
        app.delegate = appDelegate
        app.run()

        _ = appDelegate
    }
}
