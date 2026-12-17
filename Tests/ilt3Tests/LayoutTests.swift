import CoreGraphics
import Testing
@testable import ilt3

@Test func partitionSnapKeepsFineAdjustmentsAvailable() {
    for percent in 1...99 {
        let input = CGFloat(percent) / 100
        let expected: CGFloat = (48...52).contains(percent) ? 0.5 : input
        #expect(PercentageSlider.fraction(input, snapToHalf: true) == expected)
        #expect(PercentageSlider.fraction(input, snapToHalf: false) == input)
    }
    #expect(PercentageSlider.fraction(0.474, snapToHalf: true) == 0.47)
    #expect(PercentageSlider.fraction(0.526, snapToHalf: true) == 0.53)
    #expect(PercentageSlider.fraction(1, snapToHalf: false) == 1)
}

private let primary = Display(id: 1,
    frame: CGRect(x: 0, y: 0, width: 1728, height: 1117),
    visibleFrame: CGRect(x: 0, y: 0, width: 1728, height: 1084), primaryTop: 1117
)

private func leftHalf(for window: CGRect, on displays: [Display]) -> CGRect? {
    guard let display = Display.containing(window, in: displays) else { return nil }
    return LayoutOptions().region(.left, for: window, in: display.visibleFrame)
}

@Test func usesVisiblePointsOnRetinaDisplay() {
    let window = CGRect(x: 140, y: 527, width: 560, height: 400)
    #expect(leftHalf(for: window, on: [primary]) == CGRect(x: 0, y: 33, width: 864, height: 1084))
}

@Test func choosesLargestOverlapAndExcludesDockOnLeft() {
    let left = Display(id: 2,
        frame: CGRect(x: -1200, y: 200, width: 1200, height: 1200),
        visibleFrame: CGRect(x: -1141, y: 200, width: 1141, height: 1176), primaryTop: 1117
    )
    let straddling = CGRect(x: -400, y: 100, width: 600, height: 400)
    #expect(leftHalf(for: straddling, on: [primary, left])
        == CGRect(x: -1141, y: -259, width: 570, height: 1176))
}

@Test func convertsDisplayBelowPrimaryWithBottomDock() {
    let below = Display(id: 3,
        frame: CGRect(x: 200, y: -900, width: 1600, height: 900),
        visibleFrame: CGRect(x: 200, y: -840, width: 1600, height: 816), primaryTop: 1117
    )
    let window = CGRect(x: 500, y: 1200, width: 450, height: 300)
    #expect(leftHalf(for: window, on: [primary, below])
        == CGRect(x: 200, y: 1141, width: 800, height: 816))
}

@Test func ignoresDisconnectedAndEmptyFrames() {
    let offscreen = CGRect(x: 1728, y: 0, width: 500, height: 500)
    #expect(leftHalf(for: offscreen, on: [primary]) == nil)
    #expect(leftHalf(for: .zero, on: [primary]) == nil)
    #expect(leftHalf(for: offscreen, on: []) == nil)
}

@Test func complementaryTilesFillAnOddDesktop() throws {
    let area = CGRect(x: -1300, y: -700, width: 1001, height: 701)
    let options = LayoutOptions()
    func frame(_ layout: Layout) throws -> CGRect {
        try #require(options.region(layout, for: .zero, in: area))
    }
    let left = try frame(.left), right = try frame(.right)
    let top = try frame(.top), bottom = try frame(.bottom)
    #expect(left.width == 500 && right.width == 501)
    #expect(top.height == 350 && bottom.height == 351)
    #expect(left.maxX == right.minX && left.union(right) == area)
    #expect(top.maxY == bottom.minY && top.union(bottom) == area)
    #expect(try frame(.upperLeft) == left.intersection(top))
    #expect(try frame(.upperRight) == right.intersection(top))
    #expect(try frame(.lowerLeft) == left.intersection(bottom))
    #expect(try frame(.lowerRight) == right.intersection(bottom))
    #expect(try frame(.maximize) == area)
}

@Test func marginsAndPartitionsApplyIndependently() {
    let area = CGRect(x: -1200, y: 50, width: 1070, height: 850)
    let options = LayoutOptions(
        leftFraction: 0.3, topFraction: 0.75,
        leftMargin: 20, rightMargin: 40, topMargin: 30, bottomMargin: 15,
        horizontalGap: 10, verticalGap: 5
    )
    #expect(options.region(.upperLeft, for: .zero, in: area)
        == CGRect(x: -1180, y: 80, width: 300, height: 600))
    #expect(options.region(.lowerRight, for: .zero, in: area)
        == CGRect(x: -870, y: 685, width: 700, height: 200))
    #expect(options.region(.top, for: .zero, in: area)
        == CGRect(x: -1180, y: 80, width: 1010, height: 600))
    #expect(options.region(.maximize, for: .zero, in: area)
        == CGRect(x: -1180, y: 80, width: 1010, height: 805))
}

@Test func centerUsesRelativeCurrentOrFixedPoints() {
    let area = CGRect(x: -1100, y: 24, width: 1000, height: 800)
    let window = CGRect(x: 0, y: 0, width: 500, height: 300)
    var options = LayoutOptions()
    #expect(options.region(.center, for: window, in: area)
        == CGRect(x: -975, y: 124, width: 750, height: 600))
    options.centerSize = .preserve
    #expect(options.region(.center, for: window, in: area)
        == CGRect(x: -850, y: 274, width: 500, height: 300))
    options.centerSize = .fixed(CGSize(width: 1400, height: 501))
    #expect(options.region(.center, for: window, in: area)
        == CGRect(x: -1100, y: 173, width: 1000, height: 501))
}

@Test func constrainedWindowsStayCenteredWherePossible() {
    let desktop = CGRect(x: -1000, y: 33, width: 1000, height: 800)
    let target = CGRect(x: -500, y: 433, width: 500, height: 400)
    #expect(target.placing(CGSize(width: 300, height: 200), within: desktop)
        == CGRect(x: -400, y: 533, width: 300, height: 200))
    #expect(target.placing(CGSize(width: 650, height: 500), within: desktop)
        == CGRect(x: -650, y: 333, width: 650, height: 500))
    #expect(target.placing(CGSize(width: 1400, height: 980), within: desktop)
        == CGRect(x: -1000, y: 33, width: 1400, height: 980))
}

@Test func impossibleMarginsOrGapsCannotProduceInvertedFrames() {
    let area = CGRect(x: 0, y: 0, width: 800, height: 600)
    let options = LayoutOptions(leftMargin: 1000)
    for layout in Layout.allCases {
        #expect(options.region(layout, for: .zero, in: area) == nil)
    }
    let tooWide = LayoutOptions(horizontalGap: 1200)
    #expect(tooWide.region(.left, for: .zero, in: area) == nil)
    #expect(tooWide.region(.right, for: .zero, in: area) == nil)
    #expect(tooWide.region(.top, for: .zero, in: area) != nil)
}
