import CoreGraphics
import Geografy_Core_Common

/// Pin Drop's map for each region: what the camera frames, and how far a miss counts.
extension QuizRegion {
    /// What the camera frames, leaving out far territories that would shrink the continent, such as French Guiana for
    /// Europe and Hawaii for Oceania, yet holding every island country: Cabo Verde and Mauritius in Africa, Palau and
    /// the Marshall Islands in Oceania.
    var bounds: GeoBounds {
        switch self {
        case .world: GeoBounds(minLongitude: -180, maxLongitude: 180, minLatitude: -56, maxLatitude: 76)
        case .europe: GeoBounds(minLongitude: -25, maxLongitude: 45, minLatitude: 34, maxLatitude: 71)
        case .asia: GeoBounds(minLongitude: 26, maxLongitude: 146, minLatitude: -11, maxLatitude: 56)
        case .africa: GeoBounds(minLongitude: -26, maxLongitude: 60, minLatitude: -36, maxLatitude: 38)
        case .northAmerica: GeoBounds(minLongitude: -140, maxLongitude: -52, minLatitude: 7, maxLatitude: 62)
        case .southAmerica: GeoBounds(minLongitude: -82, maxLongitude: -34, minLatitude: -56, maxLatitude: 13)
        case .oceania: GeoBounds(minLongitude: 112, maxLongitude: 180, minLatitude: -48, maxLatitude: 12)
        }
    }

    /// How far across the region is, from corner to corner. Scores scale with it, so missing by
    /// 300 km costs more in Europe than on the whole world map.
    var spanKilometers: Double {
        let bounds = bounds
        return PinDropGeometry.distanceKilometers(
            from: GeoCoordinate(latitude: bounds.minLatitude, longitude: bounds.minLongitude),
            to: GeoCoordinate(latitude: bounds.maxLatitude, longitude: bounds.maxLongitude)
        )
    }

    /// The region's frame in map coordinates.
    var mapRect: CGRect {
        let bounds = bounds
        return MapProjection.boundingRect(
            minLongitude: bounds.minLongitude,
            maxLongitude: bounds.maxLongitude,
            minLatitude: bounds.minLatitude,
            maxLatitude: bounds.maxLatitude
        )
    }
}

// MARK: - GeoBounds
struct GeoBounds: Equatable, Sendable {
    let minLongitude: Double
    let maxLongitude: Double
    let minLatitude: Double
    let maxLatitude: Double
}
