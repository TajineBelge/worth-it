import Foundation
import Vision

/// Lit le texte d'une image, sur le téléphone, sans réseau.
enum TextReader {
    static func lines(in image: Data) async throws -> [String] {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    continuation.resume(returning: try read(image))
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private static func read(_ image: Data) throws -> [String] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        // La correction automatique abîme les noms de rue.
        request.usesLanguageCorrection = false

        let supported = (try? request.supportedRecognitionLanguages()) ?? []
        let wanted = ["nl-NL", "fr-FR", "en-US"].filter(supported.contains)
        if !wanted.isEmpty { request.recognitionLanguages = wanted }

        try VNImageRequestHandler(data: image, options: [:]).perform([request])

        return (request.results ?? [])
            .sorted { $0.boundingBox.maxY > $1.boundingBox.maxY }
            .compactMap { $0.topCandidates(1).first?.string }
    }
}
