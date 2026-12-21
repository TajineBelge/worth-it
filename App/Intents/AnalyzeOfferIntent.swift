import AppIntents
import SwiftUI
import UniformTypeIdentifiers

/// Action « Analyser la course », visible dans l'app Raccourcis.
/// Elle reçoit la capture d'écran, puis affiche le score par-dessus l'app ouverte.
struct AnalyzeOfferIntent: AppIntent {
    static let title: LocalizedStringResource = "Analyser la course"
    static let description = IntentDescription(
        "Lit les adresses sur une capture d'écran et donne la rentabilité de la course sur 100 %."
    )
    static let openAppWhenRun = false

    @Parameter(
        title: "Capture d'écran",
        supportedContentTypes: [.image],
        inputConnectionBehavior: .connectToPreviousIntentResult
    )
    var capture: IntentFile

    @Parameter(title: "Dernière course", default: false)
    var lastRide: Bool

    static var parameterSummary: some ParameterSummary {
        Summary("Analyser la course dans \(\.$capture)") {
            \.$lastRide
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog & ShowsSnippetView {
        let result = try await OfferAnalyzer.analyze(image: capture.data, lastRide: lastRide)
        return .result(
            value: result.score.spoken,
            dialog: IntentDialog("\(result.score.short)"),
            view: ScoreCard(result: result, compact: true)
        )
    }
}
