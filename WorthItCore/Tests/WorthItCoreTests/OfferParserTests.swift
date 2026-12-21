import XCTest
@testable import WorthItCore

/// Disposition d'un vrai écran, avec un resto et des adresses inventés.
final class OfferParserTests: XCTestCase {
    private let map = [
        "00:33", "MUIDE", "Wondelgemse", "meersen", "Refuser", "MARIAKERKE",
        "Château des Comtes", "N70a", "N466", "DAMPOORT", "Gand", "GENTBRUGGE",
        "LEDEBERG", "Hôpital Universitaire", "de Gand", "MOSCOU", "Google"
    ]

    func testRealLayout() {
        let offer = OfferParser.parse(map + [
            "4,95 €", "2 arrêts",
            "Pizza Luna", "Voorbeeldstraat 5 9000 Gent, 9000",
            "Livraison à la clientèle", "testvest  12, 9000", "Accepter"
        ])
        XCTAssertEqual(offer.price, 4.95)
        XCTAssertEqual(offer.stops, 2)
        XCTAssertEqual(offer.addresses, ["Voorbeeldstraat 5 9000 Gent", "testvest 12, 9000, België"])
        XCTAssertTrue(offer.isComplete)
    }

    func testStreetNamesOnTheMapAreIgnored() {
        let offer = OfferParser.parse(["Kortrijksesteenweg 40", "Veldstraat"] + map + [
            "4,95 €", "2 arrêts", "Resto", "Voorbeeldstraat 5 9000 Gent, 9000",
            "Livraison à la clientèle", "Testlaan 8, 9050", "Accepter"
        ])
        XCTAssertEqual(offer.addresses, ["Voorbeeldstraat 5 9000 Gent", "Testlaan 8, 9050, België"])
    }

    func testThreeStops() {
        let offer = OfferParser.parse([
            "9,90 €", "3 arrêts", "Resto", "Voorbeeldstraat 5 9000 Gent, 9000",
            "Livraison à la clientèle", "Testlaan 8, 9000",
            "Livraison à la clientèle", "Proefplein 3, 9000", "Accepter"
        ])
        XCTAssertEqual(offer.price, 9.9)
        XCTAssertEqual(offer.addresses.count, 3)
        XCTAssertTrue(offer.isComplete)
    }

    func testMissingStopIsDetected() {
        let offer = OfferParser.parse([
            "9,90 €", "3 arrets", "Voorbeeldstraat 5 9000 Gent, 9000", "Testlaan 8, 9000"
        ])
        XCTAssertEqual(offer.stops, 3)
        XCTAssertFalse(offer.isComplete)
    }

    func testTwoRestaurantsThenTwoCustomers() {
        let offer = OfferParser.parse([
            "Nouvelles commandes !", "9.00 €", "Resto A", "Voorbeeldstraat 5, 9000 Gent",
            "Resto B", "Rue du Test 70, 9000 Gent", "Testlaan 8, 9000 Gent", "Proefplein 3, 9000 Gent,",
            "Accepter et y aller"
        ])
        XCTAssertEqual(offer.price, 9)
        XCTAssertEqual(offer.expectedStops, 4)
        XCTAssertEqual(offer.addresses.last, "Proefplein 3, 9000 Gent")
        XCTAssertFalse(offer.isAddOn)
    }

    func testAddOnOrder() {
        let offer = OfferParser.parse([
            "Voulez-vous accepter une autre commande de", "Resto ?", "+€3.99",
            "Resto", "Voorbeeldstraat 6, 9000 Gent", "Testlaan 12, 9000 Gent,", "Belgium"
        ])
        XCTAssertEqual(offer.price, 3.99)
        XCTAssertTrue(offer.isAddOn)
        XCTAssertEqual(offer.addresses, ["Voorbeeldstraat 6, 9000 Gent", "Testlaan 12, 9000 Gent"])
    }

    func testDoublePayCountsInTheScore() {
        let legs = Legs(toRestaurant: 1, toCustomer: 5, back: 1.5)
        let settings = ScoreSettings()
        let single = ScoreEngine.evaluate(legs, settings: settings, price: 4.95)
        let double = ScoreEngine.evaluate(legs, settings: settings, price: 9.9)
        XCTAssertEqual(single, ScoreEngine.evaluate(legs, settings: settings))
        XCTAssertEqual(single.minutes, 35)
        XCTAssertEqual(double.minutes, 35)
        XCTAssertEqual(single.percent, 33)
        XCTAssertEqual(double.percent, 92)
    }
}
