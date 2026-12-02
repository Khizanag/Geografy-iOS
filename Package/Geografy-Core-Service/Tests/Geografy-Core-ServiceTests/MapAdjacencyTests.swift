import CoreGraphics
import Geografy_Core_Common
@testable import Geografy_Core_Service
import Testing

@Suite("MapAdjacency")
struct MapAdjacencyTests {
    @Test("Coasts facing each other across a short stretch of sea are nearby")
    func acrossTheSea() {
        let adjacency = MapAdjacency.build(from: [
            Self.square(id: "QA1", CGRect(x: 0, y: 0, width: 100, height: 100)),
            Self.square(id: "QB1", CGRect(x: 110, y: 0, width: 100, height: 100)),
        ])

        #expect(adjacency.nearby["QA1"] == ["QB1"])
        #expect(adjacency.nearby["QB1"] == ["QA1"])
        #expect(adjacency.neighbors["QA1"] == nil)
    }

    @Test("Two countries with a third between them are not nearby: the land between keeps them apart")
    func landBetween() {
        let adjacency = MapAdjacency.build(from: [
            Self.square(id: "QA2", CGRect(x: 0, y: 300, width: 100, height: 100)),
            Self.square(id: "QM2", CGRect(x: 100, y: 290, width: 10, height: 120)),
            Self.square(id: "QB2", CGRect(x: 110, y: 300, width: 100, height: 100)),
        ])

        #expect(adjacency.nearby["QA2"]?.contains("QB2") != true)
        #expect(adjacency.neighbors["QM2"] == ["QA2", "QB2"])
    }
}

// MARK: - Helpers
private extension MapAdjacencyTests {
    static func square(id: String, _ rect: CGRect) -> CountryShape {
        CountryShape(
            id: id,
            name: id,
            continent: "",
            polygons: [CGPath(rect: rect, transform: nil)],
            centroid: CGPoint(x: rect.midX, y: rect.midY),
            boundingBox: rect,
            color: .gray
        )
    }
}
