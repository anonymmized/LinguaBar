import AppKit
import AVFoundation
import Combine

@MainActor
final class Translator: ObservableObject {
    @Published var input = ""
    @Published var output = ""
    @Published var source: Language
    @Published var target: Language
    @Published var error = ""
    @Published var busy = false
    @Published var copied = false
    @Published var pinned = false
    @Published var settings = false
    @Published var focusRequest = 0
    @Published var history = TranslationHistoryStore.shared.records

    private let defaults = UserDefaults.standard
    private let service = TranslationService()
    private let speaker = AVSpeechSynthesizer()
    private var request: Task<Void, Never>?
    private var feedback: Task<Void, Never>?

    init() {
        source = languages.first { $0.code == UserDefaults.standard.string(forKey: "sourceLanguageCode") } ?? languages[1]
        target = languages.first { $0.code == UserDefaults.standard.string(forKey: "targetLanguageCode") } ?? languages[0]
        if source == target { target = source == languages[0] ? languages[1] : languages[0] }
    }

    func choose(_ language: Language, from: Bool) {
        if language == (from ? target : source) {
            swap()
        } else {
            if from { source = language } else { target = language }
            savePair()
            translate(automatic: true)
        }
    }

    private func savePair() {
        defaults.set(source.code, forKey: "sourceLanguageCode")
        defaults.set(target.code, forKey: "targetLanguageCode")
    }

    func swap() {
        (source, target) = (target, source)
        savePair()
        if !output.isEmpty { input = output }
        translate(automatic: true)
    }

    func edit(_ text: String, immediate: Bool = false) {
        input = text
        if defaults.bool(forKey: "smartDirection"), source.code == "ru" || target.code == "ru" {
            var balance = 0
            for scalar in text.unicodeScalars where scalar.properties.isAlphabetic {
                switch scalar.value {
                case 0x400...0x52F: balance += 1
                case 65...90, 97...122, 0xC0...0x24F: balance -= 1
                default: break
                }
            }
            if balance != 0 && (balance > 0) != (source.code == "ru") {
                (source, target) = (target, source)
                savePair()
            }
        }
        translate(automatic: !immediate)
    }

    func paste() {
        guard let text = NSPasteboard.general.string(forType: .string), !text.isEmpty else {
            error = "В буфере нет текста"
            return
        }
        edit(text, immediate: true)
    }

    func scanClipboard() {
        let clipboard = NSPasteboard.general
        guard let data = clipboard.data(forType: .png) ?? clipboard.data(forType: .tiff) else {
            error = "Скопируйте изображение"
            return
        }
        reset()
        busy = true
        request = Task {
            defer { if !Task.isCancelled { busy = false } }
            let text = try? await ImageReader.text(in: data)
            guard !Task.isCancelled else { return }
            guard let text, !text.isEmpty else {
                error = "Текст не найден"
                return
            }
            edit(text)
        }
    }

    private func reset() {
        request?.cancel()
        speaker.stopSpeaking(at: .immediate)
        copied = false
        busy = false
        error = ""
        output = ""
    }

    func translate(automatic: Bool = false) {
        reset()
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !automatic || defaults.bool(forKey: "autoTranslate") else { return }
        request = Task { [source, target] in
            do {
                if automatic { try await Task.sleep(for: .milliseconds(450)) }
                try Task.checkCancellation()
                busy = true
                defer { if !Task.isCancelled { busy = false } }
                let result = try await service.translate(text, from: source, to: target)
                try Task.checkCancellation()
                output = result
                if target.code == "ru", result.range(of: #"[А-Яа-яЁё]"#, options: .regularExpression) == nil,
                   result.filter(\.isLetter).count > 5 {
                    error = "Нет кириллицы"
                    return
                }
                if defaults.bool(forKey: "keepHistory") {
                    TranslationHistoryStore.shared.add(.init(sourceCode: source.code, targetCode: target.code,
                                                             input: text, output: result, createdAt: Date()))
                    history = TranslationHistoryStore.shared.records
                }
                if defaults.bool(forKey: "copyAfterTranslation") { copy() }
            } catch {
                guard !Task.isCancelled else { return }
                if case TranslationService.TranslationError.serviceRejected(let reason) = error {
                    self.error = reason
                } else {
                    self.error = "Нет связи с сервисом перевода"
                }
            }
        }
    }

    func clearHistory() {
        TranslationHistoryStore.shared.clear()
        history = []
    }

    func restore(_ item: TranslationRecord) {
        guard let from = languages.first(where: { $0.code == item.sourceCode }),
              let to = languages.first(where: { $0.code == item.targetCode }) else { return }
        reset()
        source = from
        target = to
        savePair()
        input = item.input
        output = item.output
    }

    func copy() {
        guard !output.isEmpty else { return }
        NSPasteboard.general.clearContents()
        copied = NSPasteboard.general.setString(output, forType: .string)
        feedback?.cancel()
        feedback = Task {
            try? await Task.sleep(for: .seconds(1.4))
            if !Task.isCancelled { copied = false }
        }
    }

    func speak() {
        if speaker.isSpeaking {
            speaker.stopSpeaking(at: .immediate)
            return
        }
        let speech = AVSpeechUtterance(string: output)
        speech.voice = AVSpeechSynthesisVoice(language: target.code)
        speaker.speak(speech)
    }
}
