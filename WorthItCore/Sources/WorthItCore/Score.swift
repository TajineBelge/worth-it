import Foundation

/// Niveau de demande du moment. Il déplace les seuils du verdict, jamais le score.
public enum Demand: String, Codable, CaseIterable, Sendable {
    case calm
    case normal
    case rush

    public var label: String {
        switch self {
        case .calm: return "Calme"
        case .normal: return "Normal"
        case .rush: return "Rush"
        }
    }

    /// Score minimum pour « Accepte ».
    public var acceptFrom: Int {
        switch self {
        case .calm: return 50
        case .normal: return 70
        case .rush: return 80
        }
    }

    /// Score minimum pour « Moyen ». En dessous : « Refuse ».
    public var maybeFrom: Int {
        switch self {
        case .calm: return 25
        case .normal: return 40
        case .rush: return 55
        }
    }
}

public enum Verdict: String, Codable, Sendable {
    case accept
    case maybe
    case refuse

    public var label: String {
        switch self {
        case .accept: return "Accepte"
        case .maybe: return "Moyen"
        case .refuse: return "Refuse"
        }
    }
}

public struct ScoreSettings: Codable, Equatable, Sendable {
    /// Montant fixe payé par course, en euros.
    public var pricePerOrder: Double
    /// Attente moyenne au restaurant, en minutes.
    public var waitMinutes: Double
    /// Vitesse moyenne à vélo, en km/h.
    public var speedKmh: Double
    /// Durée totale qui donne 100 %.
    public var idealMinutes: Double
    /// Durée totale qui donne 0 %.
    public var maxMinutes: Double
    public var demand: Demand

    public init(
        pricePerOrder: Double = 4.95,
        waitMinutes: Double = 5,
        speedKmh: Double = 15,
        idealMinutes: Double = 15,
        maxMinutes: Double = 45,
        demand: Demand = .normal
    ) {
        self.pricePerOrder = pricePerOrder
        self.waitMinutes = waitMinutes
        self.speedKmh = speedKmh
        self.idealMinutes = idealMinutes
        self.maxMinutes = maxMinutes
        self.demand = demand
    }
}

/// Distances à vélo d'une course, en kilomètres.
public struct Legs: Codable, Equatable, Sendable {
    public var toRestaurant: Double
    public var toCustomer: Double
    /// Du client à la zone active, ou du client à la maison pour la dernière course.
    public var back: Double
    /// De la position actuelle à la maison. Rempli seulement pour la dernière course.
    public var directHome: Double?

    public init(toRestaurant: Double, toCustomer: Double, back: Double, directHome: Double? = nil) {
        self.toRestaurant = toRestaurant
        self.toCustomer = toCustomer
        self.back = back
        self.directHome = directHome
    }
}

public struct Score: Equatable, Sendable {
    /// Rentabilité de 0 à 100.
    public let percent: Int
    /// Temps total compté. Pour la dernière course : le détour seulement.
    public let minutes: Int
    public let eurosPerHour: Double
    public let verdict: Verdict
    public let isLastRide: Bool

    /// Phrase prévue pour l'action « Énoncer le texte » de Raccourcis.
    public var spoken: String {
        let time = isLastRide ? "\(minutes) minutes de détour" : "\(minutes) minutes"
        return "\(verdict.label). \(percent) pour cent, \(time)."
    }

    /// Texte court pour l'affichage.
    public var short: String {
        let time = isLastRide ? "\(minutes) min de détour" : "\(minutes) min"
        return "\(percent) % · \(time) · \(verdict.label)"
    }
}

public enum ScoreEngine {
    /// `price` est le montant lu à l'écran. Une course payée le double a droit à deux fois plus de temps.
    public static func evaluate(_ legs: Legs, settings: ScoreSettings, price: Double? = nil) -> Score {
        var km = legs.toRestaurant + legs.toCustomer + legs.back
        if let direct = legs.directHome {
            km = max(0, km - direct)
        }

        let speed = max(settings.speedKmh, 1)
        let minutes = km / speed * 60 + settings.waitMinutes

        let basePrice = max(settings.pricePerOrder, 0.01)
        let paid = price.flatMap { $0 > 0 ? $0 : nil } ?? basePrice
        let minutesPerOrder = minutes * basePrice / paid

        // L'échelle garde au moins une minute d'écart pour éviter une division par zéro.
        let range = max(settings.maxMinutes - settings.idealMinutes, 1)
        let raw = (settings.idealMinutes + range - minutesPerOrder) / range * 100
        let percent = Int(min(100, max(0, raw)).rounded())

        let verdict: Verdict
        if percent >= settings.demand.acceptFrom {
            verdict = .accept
        } else if percent >= settings.demand.maybeFrom {
            verdict = .maybe
        } else {
            verdict = .refuse
        }

        return Score(
            percent: percent,
            minutes: Int(minutes.rounded()),
            eurosPerHour: paid / max(minutes, 1) * 60,
            verdict: verdict,
            isLastRide: legs.directHome != nil
        )
    }
}
