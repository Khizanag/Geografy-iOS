import CoreGraphics
@testable import Geografy_Core_Map
import Testing

@Suite("Outline zoom")
struct OutlineZoomTests {
    static let size = CGSize(width: 300, height: 200)

    @Test("A pinch keeps the point under the fingers where it is")
    func zoomKeepsAnchor() {
        let anchor = CGPoint(x: 220, y: 60)
        let mapPoint = anchor.applying(OutlineZoom.fitted.transform(in: Self.size).inverted())

        let zoomed = OutlineZoom.fitted.zoomed(to: 3, around: anchor, in: Self.size)
        let onScreen = mapPoint.applying(zoomed.transform(in: Self.size))

        #expect(abs(onScreen.x - anchor.x) < 0.001)
        #expect(abs(onScreen.y - anchor.y) < 0.001)
    }

    @Test("Zoom stays between the whole map and the closest view", arguments: [0.2, 1, 4, 50])
    func scaleLimits(requested: CGFloat) {
        let zoomed = OutlineZoom.fitted.zoomed(to: requested, around: .zero, in: Self.size)

        #expect(zoomed.scale >= 1)
        #expect(zoomed.scale <= OutlineZoom.maxScale)
    }

    @Test("The map can't be dragged past its own edge")
    func panStaysOnMap() {
        let zoomed = OutlineZoom(scale: 2, offset: .zero)

        let panned = zoomed.panned(by: CGSize(width: 1_000, height: -1_000), in: Self.size)

        #expect(panned.offset == CGSize(width: 150, height: -100))
    }

    @Test("The whole map doesn't move at all")
    func fittedDoesNotPan() {
        let panned = OutlineZoom.fitted.panned(by: CGSize(width: 40, height: 40), in: Self.size)

        #expect(panned == .fitted)
    }
}
