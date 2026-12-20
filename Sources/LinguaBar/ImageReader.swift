import Vision

enum ImageReader {
    static func text(in data: Data) async throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        let available = try request.supportedRecognitionLanguages()
        request.recognitionLanguages = ["ru-RU", "en-US", "es-ES", "it-IT", "fr-FR"].filter(available.contains)
        request.automaticallyDetectsLanguage = true
        try VNImageRequestHandler(data: data).perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    }
}
