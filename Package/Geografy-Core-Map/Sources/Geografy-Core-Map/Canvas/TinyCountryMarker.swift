import Geografy_Core_Common
import SwiftUI

/// A dot on a country too small to see at the map's zoom, so it can still be seen and tapped: the Vatican beside
/// Rome, Monaco on the Riviera.
enum TinyCountryMarker {
    /// A country drawn smaller than this, in points, gets a dot.
    static let tinySize: CGFloat = 6
    /// Dots show from about a continent's zoom in; across the whole world dozens of them would crowd it.
    static let minimumScale: CGFloat = 0.8
    /// Small enough that neighbours such as Monaco, San Marino, and the Vatican keep their own dots.
    static let radius: CGFloat = 4
    /// Half the 44-point touch target, so a tap beside the dot still reaches it.
    static let hitRadius: CGFloat = 22

    /// Where the dot sits, in map coordinates; nil when the country shows by itself or the map is zoomed too far out.
    static func center(of shape: CountryShape, scale: CGFloat) -> CGPoint? {
        guard scale >= minimumScale else { return nil }
        let bounds = shape.boundingBox
        guard max(bounds.width, bounds.height) * scale < tinySize else { return nil }
        return CGPoint(x: bounds.midX, y: bounds.midY)
    }

    /// A circle of `radius` points around a point on screen.
    static func path(at screenPoint: CGPoint, radius: CGFloat = radius) -> Path {
        Path(ellipseIn: CGRect(origin: screenPoint, size: .zero).insetBy(dx: -radius, dy: -radius))
    }
}
