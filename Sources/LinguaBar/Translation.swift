import Foundation

struct Language: Hashable, Sendable {
    let name: String
    let shortName: String
    let code: String
}

let languages: [Language] = [
    Language(name: "Русский", shortName: "RU", code: "ru"),
    Language(name: "English", shortName: "EN", code: "en"),
    Language(name: "Français", shortName: "FR", code: "fr"),
    Language(name: "Italiano", shortName: "IT", code: "it"),
    Language(name: "Español", shortName: "ES", code: "es")
]

struct TranslationRecord: Codable, Equatable {
    let sourceCode: String
    let targetCode: String
    let input: String
    let output: String
    let createdAt: Date

    var title: String {
        let compactInput = input.replacingOccurrences(of: "\n", with: " ")
        let compactOutput = output.replacingOccurrences(of: "\n", with: " ")
        return "\(sourceCode.uppercased()) → \(targetCode.uppercased())  \(compactInput) → \(compactOutput)"
    }
}

@MainActor
final class TranslationHistoryStore {
    static let shared = TranslationHistoryStore()

    private let defaults = UserDefaults.standard
    private let key = "translationHistory"
    private(set) var records: [TranslationRecord] = []

    private init() {
        load()
    }

    func add(_ record: TranslationRecord) {
        let duplicate = records.first {
            $0.sourceCode == record.sourceCode &&
            $0.targetCode == record.targetCode &&
            $0.input == record.input &&
            $0.output == record.output
        }

        if duplicate != nil {
            records.removeAll { $0 == duplicate }
        }

        records.insert(record, at: 0)
        records = Array(records.prefix(20))
        save()
    }

    func clear() {
        records.removeAll()
        defaults.removeObject(forKey: key)
    }

    private func load() {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode([TranslationRecord].self, from: data)
        else { return }

        records = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(records) else { return }
        defaults.set(data, forKey: key)
    }
}

final class TranslationService: @unchecked Sendable {
    enum TranslationError: Error {
        case emptyText
        case invalidURL
        case noResult
        case serviceRejected(String)
    }

    private let session: URLSession
    private let fallback = LocalPhrasebook()
    private let cache = TranslationCache.shared

    init(session: URLSession = .shared) {
        self.session = session
    }

    func translate(_ text: String, from source: Language, to target: Language) async throws -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw TranslationError.emptyText }
        guard source != target else { return trimmed }

        if let local = fallback.translate(trimmed, from: source.code, to: target.code) {
            return local
        }

        if let cached = await cache.value(for: trimmed, source: source.code, target: target.code) {
            return cached
        }

        var components = URLComponents(string: "https://api.mymemory.translated.net/get")
        components?.queryItems = [
            URLQueryItem(name: "q", value: trimmed),
            URLQueryItem(name: "langpair", value: "\(source.code)|\(target.code)")
        ]
        guard let url = components?.url else { throw TranslationError.invalidURL }

        var request = URLRequest(url: url)
        request.timeoutInterval = 8
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let (data, _) = try await session.data(for: request)
        let decoded = try JSONDecoder().decode(MyMemoryResponse.self, from: data)
        if let status = decoded.responseStatus, status >= 400 {
            throw TranslationError.serviceRejected(decoded.responseDetails ?? "Translation service rejected the request")
        }
        let result = decoded.responseData.translatedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !result.isEmpty else { throw TranslationError.noResult }
        await cache.set(result, for: trimmed, source: source.code, target: target.code)
        return result
    }
}

private struct MyMemoryResponse: Decodable {
    struct ResponseData: Decodable {
        let translatedText: String
    }

    let responseData: ResponseData
    let responseStatus: Int?
    let responseDetails: String?
}

private actor TranslationCache {
    static let shared = TranslationCache()

    private let defaults = UserDefaults.standard
    private let key = "translationCache"
    private var storage: [String: String] = [:]

    private init() {
        storage = defaults.dictionary(forKey: key) as? [String: String] ?? [:]
    }

    func value(for text: String, source: String, target: String) -> String? {
        storage[cacheKey(text: text, source: source, target: target)]
    }

    func set(_ value: String, for text: String, source: String, target: String) {
        storage[cacheKey(text: text, source: source, target: target)] = value

        if storage.count > 200 {
            storage = Dictionary(storage.prefix(160).map { ($0.key, $0.value) }, uniquingKeysWith: { first, _ in first })
        }

        defaults.set(storage, forKey: key)
    }

    private func cacheKey(text: String, source: String, target: String) -> String {
        "\(source)|\(target)|\(text.lowercased())"
    }
}

private final class LocalPhrasebook: Sendable {
    private let entries: [String: [String: String]] = [
        "ru|en": [
            "привет": "hello",
            "доброе утро": "good morning",
            "добрый вечер": "good evening",
            "спасибо": "thank you",
            "пожалуйста": "please",
            "как дела?": "how are you?",
            "до свидания": "goodbye"
        ],
        "en|ru": [
            "hello": "привет",
            "good morning": "доброе утро",
            "good evening": "добрый вечер",
            "thank you": "спасибо",
            "please": "пожалуйста",
            "how are you?": "как дела?",
            "goodbye": "до свидания"
        ],
        "en|fr": [
            "hello": "bonjour",
            "thank you": "merci",
            "please": "s'il vous plaît",
            "goodbye": "au revoir"
        ],
        "en|it": [
            "hello": "ciao",
            "thank you": "grazie",
            "please": "per favore",
            "goodbye": "arrivederci"
        ],
        "en|es": [
            "hello": "hola",
            "thank you": "gracias",
            "please": "por favor",
            "goodbye": "adiós"
        ]
    ]

    func translate(_ text: String, from source: String, to target: String) -> String? {
        let key = "\(source)|\(target)"
        let normalized = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        return entries[key]?[normalized]
    }
}
