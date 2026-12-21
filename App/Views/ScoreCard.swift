import WorthItCore
import SwiftUI

extension Verdict {
    var color: Color {
        switch self {
        case .accept: return Color(red: 0.09, green: 0.47, blue: 0.27)
        case .maybe: return Color(red: 0.62, green: 0.36, blue: 0.02)
        case .refuse: return Color(red: 0.70, green: 0.14, blue: 0.14)
        }
    }

    var symbol: String {
        switch self {
        case .accept: return "checkmark.circle.fill"
        case .maybe: return "questionmark.circle.fill"
        case .refuse: return "xmark.circle.fill"
        }
    }
}

/// Carte du score. Grands chiffres : elle doit se lire à travers une poche de guidon.
struct ScoreCard: View {
    let result: OfferResult
    var compact = false

    private var score: Score { result.score }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                Text("\(score.percent) %")
                    .font(.system(size: compact ? 60 : 68, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Label(score.verdict.label, systemImage: score.verdict.symbol)
                        .font(.title3.bold())
                    Text(timeText)
                        .font(.headline)
                    if !score.isLastRide {
                        Text("\(score.eurosPerHour, specifier: "%.1f") €/h")
                            .font(.subheadline)
                    }
                }
            }

            if !compact {
                Divider().overlay(.white.opacity(0.5))
                leg("Vers le resto", result.legs.toRestaurant)
                leg("Vers le client", result.legs.toCustomer)
                leg(score.isLastRide ? "Client à chez toi" : "Retour en zone", result.legs.back)
                if let direct = result.legs.directHome {
                    leg("Rentrer en direct (déduit)", direct)
                }
            }

            ForEach(result.warnings, id: \.self) { warning in
                Label(warning, systemImage: "exclamationmark.triangle")
                    .font(.footnote)
            }
        }
        .foregroundStyle(.white)
        .padding(20)
        .background(score.verdict.color, in: RoundedRectangle(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }

    private var timeText: String {
        score.isLastRide ? "\(score.minutes) min de détour" : "\(score.minutes) min"
    }

    private func leg(_ name: String, _ km: Double) -> some View {
        HStack {
            Text(name)
            Spacer()
            Text("\(km, specifier: "%.1f") km").monospacedDigit()
        }
        .font(.subheadline)
    }
}
