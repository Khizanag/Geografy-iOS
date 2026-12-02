import CoreGraphics
import Foundation
import Geografy_Core_Common
@testable import Geografy_Feature_Play
import SwiftUI
import Testing

// MARK: - Geometry
@Suite("PinDrop geometry")
struct PinDropGeometryTests {
    @Test("Madrid to Paris is about 1,050 km")
    func madridToParis() {
        let madrid = GeoCoordinate(latitude: 40.4168, longitude: -3.7038)
        let paris = GeoCoordinate(latitude: 48.8566, longitude: 2.3522)

        let distance = PinDropGeometry.distanceKilometers(from: madrid, to: paris)

        #expect(abs(distance - 1_053) < 10)
    }

    @Test("A place is no distance from itself")
    func zeroDistance() {
        let tbilisi = GeoCoordinate(latitude: 41.7151, longitude: 44.8271)
        #expect(PinDropGeometry.distanceKilometers(from: tbilisi, to: tbilisi) < 0.001)
    }

    @Test("The nearest point of a square lies on its closest edge")
    func nearestPointOnEdge() throws {
        let square = CGPath(rect: CGRect(x: 0, y: 0, width: 10, height: 10), transform: nil)

        let nearest = try #require(PinDropGeometry.nearestPoint(to: CGPoint(x: 15, y: 5), on: [square]))

        #expect(nearest == CGPoint(x: 10, y: 5))
    }

    @Test("The nearest point to a far corner is the corner")
    func nearestPointAtCorner() throws {
        let square = CGPath(rect: CGRect(x: 0, y: 0, width: 10, height: 10), transform: nil)

        let nearest = try #require(PinDropGeometry.nearestPoint(to: CGPoint(x: -4, y: -4), on: [square]))

        #expect(nearest == .zero)
    }

    @Test("A map point and its place agree")
    func projectionRoundTrip() {
        let point = MapProjection.project(longitude: 44.8, latitude: 41.7)
        let coordinate = GeoCoordinate(mapPoint: point)

        #expect(abs(coordinate.latitude - 41.7) < 0.0001)
        #expect(abs(coordinate.longitude - 44.8) < 0.0001)
    }
}

// MARK: - Scoring
@Suite("PinDrop scoring")
struct PinDropScoringTests {
    private let europeSpan = QuizRegion.europe.spanKilometers
    private let spainArea = 505_990.0

    @Test("A pin inside the country earns full accuracy and a bullseye")
    func insideIsPerfect() {
        let score = PinDropScoring.score(
            distanceKilometers: 0, isInside: true, regionSpanKilometers: europeSpan,
            countryArea: spainArea, seconds: 30, streak: 0
        )

        #expect(score.accuracyPoints == PinDropScoring.maxAccuracyPoints)
        #expect(score.rating == .bullseye)
        #expect(score.speedBonus == 0)
    }

    @Test("Accuracy falls as the pin lands farther away")
    func accuracyFalls() {
        let distances = [0.0, 100, 300, 800, 2_000]
        let points = distances.map { distance in
            PinDropScoring.accuracyPoints(
                distanceKilometers: distance, regionSpanKilometers: europeSpan, countryArea: spainArea
            )
        }

        #expect(points == points.sorted(by: >))
        #expect(points.last ?? 0 < 100)
    }

    @Test("A small miss of a big country is forgiven")
    func pinWidthForgiven() {
        let points = PinDropScoring.accuracyPoints(
            distanceKilometers: 30, regionSpanKilometers: europeSpan, countryArea: spainArea
        )
        #expect(points == PinDropScoring.maxAccuracyPoints)
    }

    @Test("The same miss costs less on the world map than in Europe")
    func regionScales() {
        let inEurope = PinDropScoring.accuracyPoints(
            distanceKilometers: 500, regionSpanKilometers: europeSpan, countryArea: spainArea
        )
        let onWorld = PinDropScoring.accuracyPoints(
            distanceKilometers: 500, regionSpanKilometers: QuizRegion.world.spanKilometers, countryArea: spainArea
        )
        #expect(onWorld > inEurope)
    }

    @Test("Speed pays only with accuracy")
    func speedNeedsAccuracy() {
        #expect(PinDropScoring.speedBonus(accuracyPoints: 1_000, seconds: 2) == PinDropScoring.maxSpeedBonus)
        #expect(PinDropScoring.speedBonus(accuracyPoints: 0, seconds: 2) == 0)
        #expect(PinDropScoring.speedBonus(accuracyPoints: 1_000, seconds: 25) == 0)
    }

    @Test("Excellent rounds in a row grow a multiplier, capped at 50%")
    func streakMultiplier() {
        let first = PinDropScoring.score(
            distanceKilometers: 0, isInside: true, regionSpanKilometers: europeSpan,
            countryArea: spainArea, seconds: 30, streak: 0
        )
        let third = PinDropScoring.score(
            distanceKilometers: 0, isInside: true, regionSpanKilometers: europeSpan,
            countryArea: spainArea, seconds: 30, streak: 2
        )
        let long = PinDropScoring.score(
            distanceKilometers: 0, isInside: true, regionSpanKilometers: europeSpan,
            countryArea: spainArea, seconds: 30, streak: 20
        )

        #expect(first.streakMultiplier == 1)
        #expect(abs(third.streakMultiplier - 1.2) < 0.0001)
        #expect(abs(long.streakMultiplier - 1.5) < 0.0001)
        #expect(third.total == 1_200)
    }

    @Test("A far miss breaks the streak")
    func streakBreaks() {
        let score = PinDropScoring.score(
            distanceKilometers: 3_000, isInside: false, regionSpanKilometers: europeSpan,
            countryArea: spainArea, seconds: 5, streak: 4
        )
        #expect(score.streak == 0)
        #expect(score.streakMultiplier == 1)
        #expect(score.rating == .far)
    }

    @Test("Grades follow the share of a perfect game")
    func grades() {
        #expect(PinDropScoring.grade(totalPoints: 9_600, roundCount: 10) == .s)
        #expect(PinDropScoring.grade(totalPoints: 8_000, roundCount: 10) == .a)
        #expect(PinDropScoring.grade(totalPoints: 6_500, roundCount: 10) == .b)
        #expect(PinDropScoring.grade(totalPoints: 4_000, roundCount: 10) == .c)
        #expect(PinDropScoring.grade(totalPoints: 1_000, roundCount: 10) == .d)
        #expect(PinDropScoring.grade(totalPoints: 0, roundCount: 0) == .d)
    }
}

// MARK: - Game
@Suite("PinDrop game")
@MainActor
struct PinDropGameTests {
    private let square = CGPath(rect: CGRect(x: 1_000, y: 700, width: 20, height: 20), transform: nil)

    private func round(code: String, area: Double = 300_000) -> PinDropGame.Round {
        let country = Country.sample(code: code, area: area)
        let shape = CountryShape(
            id: code, name: code, continent: "Europe", polygons: [square],
            centroid: CGPoint(x: 1_010, y: 710), boundingBox: CGRect(x: 1_000, y: 700, width: 20, height: 20),
            color: .blue
        )
        return PinDropGame.Round(country: country, shape: shape)
    }

    @Test("A pin inside scores a bullseye; the next round starts clean")
    func playThrough() throws {
        let start = Date(timeIntervalSince1970: 0)
        let game = PinDropGame(
            configuration: PinDropConfiguration(roundCount: 2),
            rounds: [round(code: "AA"), round(code: "BB")],
            now: start
        )

        game.dropPin(at: CGPoint(x: 1_010, y: 710))
        let result = try #require(game.lockIn(now: start.addingTimeInterval(3)))

        #expect(result.isInside)
        #expect(result.score.rating == .bullseye)
        #expect(game.phase == .revealed)

        game.advance()
        #expect(game.phase == .aiming)
        #expect(game.pin == nil)
        #expect(game.currentRound?.id == "BB")
    }

    @Test("A pin outside measures to the border, and the last round ends the game")
    func missAndFinish() throws {
        let game = PinDropGame(configuration: PinDropConfiguration(roundCount: 1), rounds: [round(code: "AA")])

        game.dropPin(at: CGPoint(x: 1_050, y: 710))
        let result = try #require(game.lockIn())

        #expect(!result.isInside)
        #expect(result.nearestPoint == CGPoint(x: 1_020, y: 710))
        #expect(result.distanceKilometers > 0)

        game.advance()
        #expect(game.phase == .finished)
    }

    @Test("Picking the right country is a bullseye, wherever its middle is")
    func pickRightCountry() throws {
        let target = round(code: "AA")
        let game = PinDropGame(configuration: PinDropConfiguration(roundCount: 1), rounds: [target])

        game.selectCountry(target.shape)
        let result = try #require(game.lockIn())

        #expect(result.isInside)
        #expect(result.guessedCountryCode == "AA")
        #expect(result.score.rating == .bullseye)
    }

    @Test("Picking another country measures from its middle to the answer's border")
    func pickWrongCountry() throws {
        let game = PinDropGame(configuration: PinDropConfiguration(roundCount: 1), rounds: [round(code: "AA")])
        let neighbor = CountryShape(
            id: "BB", name: "BB", continent: "Europe",
            polygons: [CGPath(rect: CGRect(x: 1_020, y: 700, width: 20, height: 20), transform: nil)],
            centroid: CGPoint(x: 1_030, y: 710), boundingBox: CGRect(x: 1_020, y: 700, width: 20, height: 20),
            color: .blue
        )

        game.selectCountry(neighbor)
        let result = try #require(game.lockIn())

        #expect(!result.isInside)
        #expect(result.guessedCountryCode == "BB")
        #expect(result.pin == CGPoint(x: 1_030, y: 710))
        #expect(result.nearestPoint == CGPoint(x: 1_020, y: 710))
        #expect(result.distanceKilometers > 0)
    }

    @Test("Locking in needs a pin")
    func lockInNeedsPin() {
        let game = PinDropGame(configuration: PinDropConfiguration(roundCount: 1), rounds: [round(code: "AA")])
        #expect(game.lockIn() == nil)
        #expect(game.phase == .aiming)
    }

    @Test("Rounds ask every country of the region, microstates too, that the region's map can show")
    func roundSelection() {
        let countries = [
            Country.sample(code: "ES", area: 505_990, continent: .europe),
            Country.sample(code: "MC", area: 2, continent: .europe),
            Country.sample(code: "JP", area: 377_975, continent: .asia),
            Country.sample(code: "FJ", area: 18_274, continent: .oceania),
            Country.sample(code: "WS", area: 2_842, continent: .oceania),
        ]
        let places = [
            ("ES", -3.7, 40.4),
            ("MC", 7.4, 43.7),
            ("JP", 139.7, 35.7),
            ("FJ", 178, -17.8),
            ("WS", -172.5, -13.6),
        ]
        let shapes = places.map { code, longitude, latitude in
            let point = MapProjection.project(longitude: longitude, latitude: latitude)
            return CountryShape(
                id: code, name: code, continent: "", polygons: [],
                centroid: point, boundingBox: CGRect(origin: point, size: CGSize(width: 1, height: 1)), color: .blue
            )
        }

        #expect(Set(rounds(in: .europe, countries: countries, shapes: shapes)) == ["ES", "MC"])
        #expect(rounds(in: .oceania, countries: countries, shapes: shapes) == ["FJ"])
        #expect(rounds(in: .world, countries: countries, shapes: shapes).count == countries.count)
        #expect(rounds(in: .world, roundCount: 2, countries: countries, shapes: shapes).count == 2)
        #expect(rounds(in: .world, roundCount: nil, countries: countries, shapes: shapes).count == countries.count)
    }

    private func rounds(
        in region: QuizRegion,
        roundCount: Int? = 10,
        countries: [Country],
        shapes: [CountryShape]
    ) -> [String] {
        var generator = SystemRandomNumberGenerator()
        return PinDropGame.makeRounds(
            for: PinDropConfiguration(region: region, roundCount: roundCount),
            countries: countries,
            shapes: shapes,
            using: &generator
        )
        .map(\.id)
    }
}

// MARK: - Records
@Suite("PinDrop records")
struct PinDropRecordsTests {
    @Test("Only a higher score becomes the record")
    func keepsBest() throws {
        let suite = "PinDropRecordsTests.keepsBest"
        let defaults = try #require(UserDefaults(suiteName: suite))
        // Cleared first too, so a run that crashed before its cleanup can't leave a record behind.
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }
        let records = PinDropRecords(defaults: defaults)
        let configuration = PinDropConfiguration()

        #expect(records.record(500, for: configuration))
        #expect(!records.record(400, for: configuration))
        #expect(records.best(for: configuration) == 500)
        #expect(records.best(for: PinDropConfiguration(region: .asia)) == 0)
        #expect(records.best(for: PinDropConfiguration(showsBorders: false)) == 0)
        #expect(records.best(for: PinDropConfiguration(roundCount: nil)) == 0)
    }

    @Test("All, finding every country, reaches another phone as All")
    func allRoundTrip() throws {
        let configuration = PinDropConfiguration(region: .asia, roundCount: nil, showsBorders: false)
        let data = try JSONEncoder().encode(configuration)
        #expect(try JSONDecoder().decode(PinDropConfiguration.self, from: data) == configuration)
    }
}

// MARK: - Fixtures
private extension Country {
    static func sample(code: String, area: Double, continent: Continent = .europe) -> Country {
        Country(
            code: code, name: code, capital: "", flagEmoji: "", continent: continent,
            area: area, population: 0, populationDensity: 0, currency: Currency(name: "", code: ""),
            languages: [], formOfGovernment: "", gdp: nil, gdpPerCapita: nil, gdpPPP: nil, organizations: []
        )
    }
}
