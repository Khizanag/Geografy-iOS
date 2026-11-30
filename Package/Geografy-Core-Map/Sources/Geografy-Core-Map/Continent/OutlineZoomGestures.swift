import Geografy_Core_DesignSystem
import SwiftUI

public extension View {
    /// Lets an outline map zoom: pinch, drag once zoomed in, double-tap to zoom in or back out, and VoiceOver's
    /// zoom actions. While zoomed in, a button in the corner shows the whole map again. Pass the same zoom to the
    /// `ContinentOutlineView`.
    func outlineZooming(_ zoom: Binding<OutlineZoom>) -> some View {
        modifier(OutlineZoomGestures(zoom: zoom))
    }
}

// MARK: - Gestures
private struct OutlineZoomGestures: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Binding var zoom: OutlineZoom

    @State private var size: CGSize = .zero
    @State private var pinchStart: OutlineZoom?
    @State private var dragStart: OutlineZoom?
    @State private var doubleTapCount = 0

    func body(content: Content) -> some View {
        content
            .contentShape(Rectangle())
            .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
            #if !os(tvOS)
            .simultaneousGesture(pinch)
            .simultaneousGesture(drag)
            .onTapGesture(count: 2) { location in toggleZoom(at: location) }
            #endif
            .haptic(.impact(weight: .light), trigger: doubleTapCount)
            .accessibilityZoomAction { action in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let scale = action.direction == .zoomIn ? zoom.scale * OutlineZoom.step : zoom.scale / OutlineZoom.step
                zoom = zoom.zoomed(to: scale, around: center, in: size)
            }
            .overlay(alignment: .topTrailing) {
                if zoom.isZoomed {
                    fitButton
                }
            }
    }

    /// Back to the whole map in one press.
    var fitButton: some View {
        GlassButton(
            String(localized: "Show Whole Map", bundle: .module),
            systemImage: "arrow.down.right.and.arrow.up.left",
            role: .secondary,
            showsTitle: false
        ) {
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.3)) {
                zoom = .fitted
            }
        }
        .controlSize(.small)
        .transition(.opacity)
    }

    #if !os(tvOS)
    var pinch: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                let start = pinchStart ?? zoom
                pinchStart = start
                zoom = start.zoomed(to: start.scale * value.magnification, around: value.startLocation, in: size)
            }
            .onEnded { _ in pinchStart = nil }
    }

    /// Moves the map only once it's zoomed in, and not while a pinch is under way.
    var drag: some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { value in
                guard pinchStart == nil, zoom.isZoomed || dragStart != nil else { return }
                let start = dragStart ?? zoom
                dragStart = start
                zoom = start.panned(by: value.translation, in: size)
            }
            .onEnded { _ in dragStart = nil }
    }
    #endif

    func toggleZoom(at location: CGPoint) {
        doubleTapCount += 1
        let target = zoom.isZoomed ? OutlineZoom.fitted : OutlineZoom.fitted.zoomed(
            to: OutlineZoom.step,
            around: location,
            in: size
        )
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.3)) {
            zoom = target
        }
    }
}
