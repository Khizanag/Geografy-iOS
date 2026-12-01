import Foundation

public enum QuizRegion: String, CaseIterable, Identifiable, Codable, Sendable {
    case world
    case africa
    case asia
    case europe
    case northAmerica
    case southAmerica
    case oceania

    public var id: String { rawValue }
}

// MARK: - Properties
extension QuizRegion: RegionSelectable {
    public var displayName: String {
        switch self {
        case .world: "World"
        case .africa: "Africa"
        case .asia: "Asia"
        case .europe: "Europe"
        case .northAmerica: "North America"
        case .southAmerica: "South America"
        case .oceania: "Oceania"
        }
    }

    public var regionIcon: String {
        switch self {
        case .world: "globe"
        case .africa: Country.Continent.africa.icon
        case .asia: Country.Continent.asia.icon
        case .europe: Country.Continent.europe.icon
        case .northAmerica: Country.Continent.northAmerica.icon
        case .southAmerica: Country.Continent.southAmerica.icon
        case .oceania: Country.Continent.oceania.icon
        }
    }
}

// MARK: - Continent
public extension QuizRegion {
    /// The region covering `continent`; the whole world for nil.
    init(continent: Country.Continent?) {
        self = Self.allCases.first { $0.continent == continent } ?? .world
    }

    /// The continent a region covers, or nil for the whole world.
    var continent: Country.Continent? {
        switch self {
        case .world: nil
        case .africa: .africa
        case .asia: .asia
        case .europe: .europe
        case .northAmerica: .northAmerica
        case .southAmerica: .southAmerica
        case .oceania: .oceania
        }
    }
}

// MARK: - Filtering
public extension QuizRegion {
    /// The region's countries. Every game asks these and every region tile counts them, so a region holds the same
    /// countries wherever it's chosen.
    func filter(_ countries: [Country]) -> [Country] {
        guard let continent else { return countries }
        return countries.filter { $0.continent == continent }
    }
}
