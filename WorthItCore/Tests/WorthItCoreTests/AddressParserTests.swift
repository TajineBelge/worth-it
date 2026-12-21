import XCTest
@testable import WorthItCore

/// Les écrans ci-dessous sont inventés. À remplacer par de vraies propositions, anonymisées.
final class AddressParserTests: XCTestCase {
    func testStreetAndPostcodeOnTwoLines() {
        let lines = [
            "23:14", "Nieuwe bestelling", "€4,95",
            "Pizza Luna", "Korenmarkt 12", "9000 Gent",
            "Overpoortstraat 45", "9000 Gent",
            "Accepteren", "Weigeren"
        ]
        XCTAssertEqual(
            AddressParser.addresses(in: lines),
            ["Korenmarkt 12, 9000 Gent", "Overpoortstraat 45, 9000 Gent"]
        )
    }

    func testAddressOnOneLine() {
        let lines = [
            "Burger Bar", "Sint-Pietersnieuwstraat 120, 9000 Gent",
            "Brusselsesteenweg 301A, 9050 Ledeberg", "Accepter"
        ]
        XCTAssertEqual(
            AddressParser.addresses(in: lines),
            ["Sint-Pietersnieuwstraat 120, 9000 Gent", "Brusselsesteenweg 301A, 9050 Ledeberg"]
        )
    }

    func testRestaurantNameContainingAStreetIsNotTakenTwice() {
        let lines = ["Frituur Korenmarkt", "Korenmarkt 22", "Coupure Links 80", "Dok Noord 7"]
        let found = AddressParser.addresses(in: lines)
        XCTAssertEqual(found.first, "Korenmarkt 22")
        XCTAssertFalse(found.contains("Frituur Korenmarkt"))
    }

    func testDistanceAndTimeNextToTheAddress() {
        let lines = ["Veldstraat 5 · 1,2 km", "12 min", "Kortrijksesteenweg 900 · 3 km"]
        XCTAssertEqual(
            AddressParser.addresses(in: lines),
            ["Veldstraat 5", "Kortrijksesteenweg 900"]
        )
    }

    func testStreetWithoutNumberIsKeptWhenNothingBetterExists() {
        XCTAssertEqual(
            AddressParser.addresses(in: ["4,95 €", "Vlaanderenstraat", "Dampoortstraat"]),
            ["Vlaanderenstraat", "Dampoortstraat"]
        )
    }

    func testRestaurantNameWithPostcode() {
        XCTAssertEqual(
            AddressParser.addresses(in: ["Pizza Luna", "9000 Gent", "Visserij 34", "9000 Gent"]),
            ["Pizza Luna, 9000 Gent", "Visserij 34, 9000 Gent"]
        )
    }

    func testFrenchStreetName() {
        XCTAssertEqual(
            AddressParser.addresses(in: ["Rue de la Loi 16, 1000 Bruxelles", "Avenue Louise 54"]),
            ["Rue de la Loi 16, 1000 Bruxelles", "Avenue Louise 54"]
        )
    }

    func testBoxNumber() {
        XCTAssertEqual(
            AddressParser.addresses(in: ["Zuidparklaan 10 bus 201", "Koestraat 3/4"]),
            ["Zuidparklaan 10 bus 201", "Koestraat 3/4"]
        )
    }

    func testScreenWithoutAddress() {
        XCTAssertEqual(AddressParser.addresses(in: ["23:14", "Aucune commande", "€0,00"]), [])
    }
}
