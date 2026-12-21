import XCTest
@testable import WorthItCore

final class ScoreTests: XCTestCase {
    private let settings = ScoreSettings()

    /// Distance totale qui donne la durée voulue avec 15 km/h et 5 min d'attente.
    private func legs(minutes: Double) -> Legs {
        Legs(toRestaurant: 0, toCustomer: (minutes - 5) / 4, back: 0)
    }

    func testReferencePoints() {
        XCTAssertEqual(ScoreEngine.evaluate(legs(minutes: 15), settings: settings).percent, 100)
        XCTAssertEqual(ScoreEngine.evaluate(legs(minutes: 21), settings: settings).percent, 80)
        XCTAssertEqual(ScoreEngine.evaluate(legs(minutes: 30), settings: settings).percent, 50)
        XCTAssertEqual(ScoreEngine.evaluate(legs(minutes: 42), settings: settings).percent, 10)
        XCTAssertEqual(ScoreEngine.evaluate(legs(minutes: 45), settings: settings).percent, 0)
    }

    func testScoreStaysBetween0And100() {
        XCTAssertEqual(ScoreEngine.evaluate(legs(minutes: 5), settings: settings).percent, 100)
        XCTAssertEqual(ScoreEngine.evaluate(legs(minutes: 200), settings: settings).percent, 0)
    }

    func testEurosPerHour() {
        let score = ScoreEngine.evaluate(legs(minutes: 30), settings: settings)
        XCTAssertEqual(score.eurosPerHour, 9.9, accuracy: 0.01)
    }

    func testReturnTripLowersTheScore() {
        let near = Legs(toRestaurant: 1, toCustomer: 2, back: 0.5)
        let far = Legs(toRestaurant: 1, toCustomer: 2, back: 4)
        XCTAssertGreaterThan(
            ScoreEngine.evaluate(near, settings: settings).percent,
            ScoreEngine.evaluate(far, settings: settings).percent
        )
    }

    func testLastRideTowardsHomeBeatsLastRideAwayFromHome() {
        // Maison à 5 km au sud. Première course vers le sud, deuxième vers le nord.
        let south = Legs(toRestaurant: 0.5, toCustomer: 5, back: 0.5, directHome: 5)
        let north = Legs(toRestaurant: 0.5, toCustomer: 2, back: 7, directHome: 5)
        let southScore = ScoreEngine.evaluate(south, settings: settings)
        let northScore = ScoreEngine.evaluate(north, settings: settings)
        XCTAssertEqual(southScore.minutes, 9)
        XCTAssertEqual(southScore.percent, 100)
        XCTAssertEqual(northScore.minutes, 23)
        XCTAssertGreaterThan(southScore.percent, northScore.percent)
        XCTAssertTrue(southScore.isLastRide)
    }

    func testDetourNeverGoesBelowTheWait() {
        let odd = Legs(toRestaurant: 0, toCustomer: 1, back: 0, directHome: 9)
        XCTAssertEqual(ScoreEngine.evaluate(odd, settings: settings).minutes, 5)
    }

    func testDemandMovesTheVerdictNotTheScore() {
        var calm = settings
        calm.demand = .calm
        var rush = settings
        rush.demand = .rush
        let ride = legs(minutes: 27)
        XCTAssertEqual(ScoreEngine.evaluate(ride, settings: calm).percent, 60)
        XCTAssertEqual(ScoreEngine.evaluate(ride, settings: rush).percent, 60)
        XCTAssertEqual(ScoreEngine.evaluate(ride, settings: calm).verdict, .accept)
        XCTAssertEqual(ScoreEngine.evaluate(ride, settings: settings).verdict, .maybe)
        XCTAssertEqual(ScoreEngine.evaluate(ride, settings: rush).verdict, .maybe)
    }

    func testBadSettingsDoNotCrash() {
        let broken = ScoreSettings(speedKmh: 0, idealMinutes: 45, maxMinutes: 15)
        let score = ScoreEngine.evaluate(legs(minutes: 30), settings: broken)
        XCTAssertTrue((0...100).contains(score.percent))
    }

    func testTexts() {
        let score = ScoreEngine.evaluate(legs(minutes: 21), settings: settings)
        XCTAssertEqual(score.spoken, "Accepte. 80 pour cent, 21 minutes.")
        XCTAssertEqual(score.short, "80 % · 21 min · Accepte")
    }
}
