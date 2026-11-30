import CoreGraphics

/// How far an outline map is zoomed in and moved. The map is drawn at that size rather than stretched, so its
/// borders stay sharp and a small country loses its ring once it's big enough to see.
public struct OutlineZoom: Equatable, Sendable {
    // MARK: - Properties
    public var scale: CGFloat
    /// How far the zoomed map is moved, in points.
    public var offset: CGSize

    /// The whole map, as it first fits.
    public static let fitted = OutlineZoom(scale: 1, offset: .zero)
    /// Close enough for Monaco on the whole world.
    public static let maxScale: CGFloat = 8
    /// One double tap or VoiceOver zoom step.
    static let step: CGFloat = 2.5

    public var isZoomed: Bool { scale > 1.01 }

    // MARK: - Init
    public init(scale: CGFloat, offset: CGSize) {
        self.scale = scale
        self.offset = offset
    }
}

// MARK: - Zooming
extension OutlineZoom {
    /// Applied after the map's fit: scales about the middle of the view, then moves by `offset`.
    func transform(in size: CGSize) -> CGAffineTransform {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        return CGAffineTransform(translationX: -center.x, y: -center.y)
            .concatenating(CGAffineTransform(scaleX: scale, y: scale))
            .concatenating(CGAffineTransform(translationX: center.x + offset.width, y: center.y + offset.height))
    }

    /// Zoomed to `newScale` with the point under `anchor` staying where it is, as under a pinch.
    func zoomed(to newScale: CGFloat, around anchor: CGPoint, in size: CGSize) -> OutlineZoom {
        let scale = min(max(newScale, 1), Self.maxScale)
        let ratio = scale / self.scale
        let fromCenter = CGSize(width: anchor.x - size.width / 2, height: anchor.y - size.height / 2)
        let offset = CGSize(
            width: fromCenter.width * (1 - ratio) + self.offset.width * ratio,
            height: fromCenter.height * (1 - ratio) + self.offset.height * ratio
        )
        return OutlineZoom(scale: scale, offset: offset).clamped(in: size)
    }

    func panned(by translation: CGSize, in size: CGSize) -> OutlineZoom {
        let offset = CGSize(width: offset.width + translation.width, height: offset.height + translation.height)
        return OutlineZoom(scale: scale, offset: offset).clamped(in: size)
    }

    /// The map always fills the view: it can't be moved past its own edge.
    func clamped(in size: CGSize) -> OutlineZoom {
        let limitX = (scale - 1) * size.width / 2
        let limitY = (scale - 1) * size.height / 2
        return OutlineZoom(
            scale: scale,
            offset: CGSize(
                width: min(max(offset.width, -limitX), limitX),
                height: min(max(offset.height, -limitY), limitY)
            )
        )
    }
}
