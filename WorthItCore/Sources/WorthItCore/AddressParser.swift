import Foundation

/// Repère les adresses dans le texte lu sur une capture d'écran.
///
/// Les lignes arrivent de haut en bas. Le résultat garde cet ordre :
/// le premier élément est le restaurant, le deuxième le client.
public enum AddressParser {
    private enum Strength: Int {
        case weak = 1    // nom de rue sans numéro
        case medium = 2  // « Coupure Links 80 » : numéro, mais pas de type de rue reconnu
        case strong = 3  // rue avec numéro, ou code postal
    }

    private struct Candidate {
        var text: String
        var strength: Strength
        var position: Int
    }

    private static let number = #"\d{1,4}\s?[A-Za-z]?(?:\s?[/-]\s?\d{1,4}[A-Za-z]?)?(?:,?\s(?:bus|bte|boîte)\s?\w{1,5})?"#

    private static let dutchStreet =
        #"[\p{L}'’.\-]*(?:straat|laan|weg|plein|kaai|lei|dreef|markt|baan|pad|hof|dok|park|berg|kouter|vest|wal|rei|plaats|brug|gracht|singel|ham|meers|veld|poort)\b"#

    private static let frenchStreet =
        #"\b(?:rue|avenue|av\.|chaussée|place|boulevard|quai|square)\s+\p{L}"#

    private static let cities = [
        "gent", "gand", "gentbrugge", "ledeberg", "mariakerke", "drongen", "wondelgem",
        "sint-amandsberg", "oostakker", "zwijnaarde", "sint-denijs-westrem", "afsnee",
        "merelbeke", "melle", "destelbergen", "heusden", "evergem", "de pinte",
        "sint-martens-latem"
    ]

    private static let ignored = [
        #"€"#,
        #"\d\s?(?:km|m|min|mins|minuten|minutes|uur|h)\b"#,
        #"^\d{1,2}[:.]\d{2}$"#,
        #"#\s?\d"#,
        #"\b(?:accepter|accepteren|accept|refuser|weigeren|afwijzen|reject|decline)\b"#,
        #"\b(?:bestelling|commande|order)\b"#
    ]

    public static func addresses(in lines: [String]) -> [String] {
        let pieces = lines
            .flatMap { $0.components(separatedBy: CharacterSet(charactersIn: "·•|")) }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        var candidates: [Candidate] = []
        for (index, piece) in pieces.enumerated() {
            if isPlaceOnly(piece) {
                attach(place: piece, at: index, pieces: pieces, candidates: &candidates)
            } else if !isIgnored(piece), let strength = strength(of: piece) {
                candidates.append(Candidate(text: piece, strength: strength, position: index))
            }
        }

        return pick(from: candidates)
    }

    // MARK: - Tri des candidats

    /// Prend d'abord les adresses sûres, puis complète jusqu'à deux.
    private static func pick(from candidates: [Candidate]) -> [String] {
        var chosen: [Candidate] = []
        for level in [Strength.strong, .medium, .weak] {
            for candidate in candidates where candidate.strength == level {
                let known = chosen.contains { normalize($0.text) == normalize(candidate.text) }
                if !known { chosen.append(candidate) }
            }
            if chosen.count >= 2 { break }
        }
        return chosen.sorted { $0.position < $1.position }.map(\.text)
    }

    /// Colle « 9000 Gent » à la ligne qui précède.
    private static func attach(
        place: String,
        at index: Int,
        pieces: [String],
        candidates: inout [Candidate]
    ) {
        if let last = candidates.indices.last, candidates[last].position == index - 1 {
            candidates[last].text += ", \(place)"
            candidates[last].strength = .strong
            candidates[last].position = index
        } else if index > 0, !isIgnored(pieces[index - 1]), !isPlaceOnly(pieces[index - 1]),
                  matches(place, #"^\d{4}\s"#) {
            candidates.append(
                Candidate(text: "\(pieces[index - 1]), \(place)", strength: .strong, position: index)
            )
        }
    }

    // MARK: - Règles

    private static func strength(of text: String) -> Strength? {
        let hasPostcode = matches(text, #"\b[1-9]\d{3}\s+\p{L}{3,}"#)
        let hasStreet = matches(text, dutchStreet) || matches(text, frenchStreet)
        let hasNumberedStreet =
            matches(text, dutchStreet + #",?\s+"# + number)
            || (matches(text, frenchStreet) && matches(text, #"\d"#))

        if hasPostcode || hasNumberedStreet { return .strong }
        if matches(text, #"^\p{L}[\p{L}'’.\- ]{3,}\s"# + number + "$") { return .medium }
        return hasStreet ? .weak : nil
    }

    private static func isPlaceOnly(_ text: String) -> Bool {
        let withoutPostcode = text
            .replacingOccurrences(of: #"^\d{4}\s+"#, with: "", options: .regularExpression)
            .lowercased()
        return cities.contains(withoutPostcode)
    }

    private static func isIgnored(_ text: String) -> Bool {
        ignored.contains { matches(text, $0) }
    }

    private static func normalize(_ text: String) -> String {
        text.lowercased().filter { $0.isLetter || $0.isNumber }
    }

    private static func matches(_ text: String, _ pattern: String) -> Bool {
        text.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }
}
