import Foundation

/// Ce que l'app retient d'une proposition affichée à l'écran.
public struct OfferText: Equatable, Sendable {
    public var price: Double?
    /// Nombre d'arrêts annoncé (« 2 arrêts »). Sert à vérifier que toutes les adresses sont lues.
    public var stops: Int?
    /// Arrêts dans l'ordre affiché : resto d'abord, client ensuite.
    public var addresses: [String]

    /// Vrai pour « +3,99 € » : une commande proposée pendant une livraison en cours.
    public var isAddOn: Bool

    public init(price: Double? = nil, stops: Int? = nil, addresses: [String] = [], isAddOn: Bool = false) {
        self.price = price
        self.stops = stops
        self.addresses = addresses
        self.isAddOn = isAddOn
    }

    /// Sans nombre d'arrêts affiché, toutes les adresses lues comptent.
    public var expectedStops: Int { max(stops ?? addresses.count, 2) }
    public var isComplete: Bool { addresses.count >= expectedStops }
}

public enum OfferParser {
    /// Le haut de l'écran est une carte pleine de noms de lieux.
    /// Seul le texte sous le prix décrit la course.
    public static func parse(_ lines: [String]) -> OfferText {
        let priceIndex = lines.lastIndex { price(in: $0) != nil }
        let sheet = priceIndex.map { Array(lines[($0 + 1)...]) } ?? lines

        return OfferText(
            price: priceIndex.flatMap { price(in: lines[$0]) },
            stops: sheet.lazy.compactMap(stops(in:)).first,
            addresses: AddressParser.addresses(in: sheet).map(clean),
            isAddOn: priceIndex.map { lines[$0].contains("+") } ?? false
        )
    }

    private static func price(in line: String) -> Double? {
        let pattern = #"^\s*\+?\s*(?:€\s?)?(\d{1,3}[,.]\d{2})\s?€?\s*$"#
        guard line.contains("€"), let text = firstGroup(pattern, in: line) else { return nil }
        return Double(text.replacingOccurrences(of: ",", with: "."))
    }

    private static func stops(in line: String) -> Int? {
        firstGroup(#"^\s*(\d{1,2})\s?(?:arr[êe]ts?|stops?|haltes?)\b"#, in: line).flatMap { Int($0) }
    }

    /// « Rue 5 9000 Gent, 9000 » devient « Rue 5 9000 Gent ».
    /// « Rue 5, 9000 » devient « Rue 5, 9000, België », plus clair pour Plans.
    static func clean(_ address: String) -> String {
        let text = address
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: " ,"))
        guard let postcode = firstGroup(#",\s?(\d{4})$"#, in: text) else { return text }
        let street = text.replacingOccurrences(of: #",\s?\d{4}$"#, with: "", options: .regularExpression)
        return street.contains(postcode) ? street : "\(street), \(postcode), België"
    }

    private static func firstGroup(_ pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: 1), in: text) else { return nil }
        return String(text[range])
    }
}
