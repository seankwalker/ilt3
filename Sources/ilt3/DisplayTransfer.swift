import CoreGraphics

enum Direction: Codable {
    case previous, next
}

extension Display {
    func neighbor(_ direction: Direction, among displays: [Display]) -> Display? {
        let ordered = displays.sorted {
            ($0.frame.minX, $0.frame.minY, $0.id) < ($1.frame.minX, $1.frame.minY, $1.id)
        }
        guard ordered.count > 1, let index = ordered.firstIndex(where: { $0.id == id }) else {
            return nil
        }
        let step = direction == .next ? 1 : -1
        return ordered[(index + step + ordered.count) % ordered.count]
    }
}

struct WindowLocation: Equatable {
    let frame: CGRect
    let display: Display

    func transferred(to destination: Display, scaleSize: Bool = true) -> CGRect? {
        let from = display.visibleFrame
        let to = destination.visibleFrame
        guard !from.isEmpty, !to.isEmpty, !frame.isEmpty else { return nil }
        func axis(_ origin: CGFloat, _ length: CGFloat, _ start: CGFloat, _ extent: CGFloat,
                  _ newStart: CGFloat, _ newExtent: CGFloat) -> (CGFloat, CGFloat) {
            let scale = newExtent / extent
            let offset = origin - start
            let size: CGFloat
            let position: CGFloat
            if scaleSize {
                // Round shared boundaries once, even on an odd-sized destination.
                position = (offset * scale).rounded()
                size = ((offset + length) * scale).rounded() - position
            } else {
                size = length
                position = ((offset + length / 2) * scale - length / 2).rounded()
            }
            let fitted = min(max(1, size), newExtent)
            return (newStart + max(0, min(position, newExtent - fitted)), fitted)
        }
        let (x, width) = axis(frame.minX, frame.width, from.minX, from.width, to.minX, to.width)
        let (y, height) = axis(frame.minY, frame.height, from.minY, from.height, to.minY, to.height)
        return CGRect(x: x, y: y, width: width, height: height)
    }

    func restored(on displays: [Display], fallback: Display) -> WindowLocation? {
        let target = displays.first(where: { $0.id == display.id }) ?? fallback
        if target.id == display.id, target.visibleFrame == display.visibleFrame { return self }
        guard let mapped = transferred(to: target) else { return nil }
        return WindowLocation(frame: mapped, display: target)
    }
}
