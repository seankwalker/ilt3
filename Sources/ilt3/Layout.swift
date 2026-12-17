import CoreGraphics

struct Display: Equatable {
    let id: UInt32
    let frame: CGRect
    let visibleFrame: CGRect

    // AppKit measures up from the primary display's bottom edge.
    // Accessibility measures down from that display's top edge, in points.
    init(id: UInt32, frame: CGRect, visibleFrame: CGRect, primaryTop: CGFloat) {
        func flipped(_ rect: CGRect) -> CGRect {
            CGRect(x: rect.minX, y: primaryTop - rect.maxY, width: rect.width, height: rect.height)
        }
        self.id = id
        self.frame = flipped(frame)
        self.visibleFrame = flipped(visibleFrame)
    }

    static func containing(_ window: CGRect, in displays: [Display]) -> Display? {
        func overlap(_ display: Display) -> CGFloat {
            let intersection = display.frame.intersection(window)
            return intersection.isNull ? 0 : intersection.width * intersection.height
        }
        guard let display = displays.max(by: { overlap($0) < overlap($1) }),
              overlap(display) > 0 else { return nil }
        return display
    }
}

enum Layout: CaseIterable, Codable {
    case left, right, top, bottom
    case upperLeft, upperRight, lowerLeft, lowerRight
    case maximize, center
}

struct LayoutOptions: Codable, Equatable {
    enum CenterSize: Codable, Equatable {
        case relative(CGSize)
        case fixed(CGSize)
        case preserve
    }

    var leftFraction: CGFloat = 0.5
    var topFraction: CGFloat = 0.5
    var leftMargin: CGFloat = 0
    var rightMargin: CGFloat = 0
    var topMargin: CGFloat = 0
    var bottomMargin: CGFloat = 0
    var horizontalGap: CGFloat = 0
    var verticalGap: CGFloat = 0
    var scaleOnTransfer = true
    var centerSize: CenterSize = .relative(CGSize(width: 0.75, height: 0.75))

    func region(_ layout: Layout, for window: CGRect, in visible: CGRect) -> CGRect? {
        let area = CGRect(
            x: visible.minX + leftMargin, y: visible.minY + topMargin,
            width: visible.width - leftMargin - rightMargin,
            height: visible.height - topMargin - bottomMargin
        )
        guard area.size.width >= 1, area.size.height >= 1, visible.contains(area) else { return nil }

        var target = area
        // Give the trailing partition the remainder so odd dimensions leave no seam.
        let leftWidth = ((area.width - horizontalGap) * leftFraction).rounded(.down)
        switch layout {
        case .left, .upperLeft, .lowerLeft:
            target.size.width = leftWidth
        case .right, .upperRight, .lowerRight:
            target.origin.x += leftWidth + horizontalGap
            target.size.width -= leftWidth + horizontalGap
        default: break
        }

        let topHeight = ((area.height - verticalGap) * topFraction).rounded(.down)
        switch layout {
        case .top, .upperLeft, .upperRight:
            target.size.height = topHeight
        case .bottom, .lowerLeft, .lowerRight:
            target.origin.y += topHeight + verticalGap
            target.size.height -= topHeight + verticalGap
        case .center:
            let size: CGSize
            switch centerSize {
            case .relative(let fractions):
                size = CGSize(width: (area.width * fractions.width).rounded(),
                              height: (area.height * fractions.height).rounded())
            case .fixed(let dimensions): size = dimensions
            case .preserve: size = window.size
            }
            target = area.placing(CGSize(width: min(area.width, size.width),
                                         height: min(area.height, size.height)), within: area)
        default: break
        }
        guard target.size.width >= 1, target.size.height >= 1, area.contains(target) else { return nil }
        return target
    }
}

extension CGRect {
    // A window may enforce its own minimum/maximum size. Keep the title bar
    // reachable even if the window cannot fit on this display.
    func placing(_ actual: CGSize, within visible: CGRect) -> CGRect {
        let x = min((midX - actual.width / 2).rounded(.down), visible.maxX - actual.width)
        let y = min((midY - actual.height / 2).rounded(.down), visible.maxY - actual.height)
        return CGRect(x: max(visible.minX, x), y: max(visible.minY, y),
                      width: actual.width, height: actual.height)
    }
}
