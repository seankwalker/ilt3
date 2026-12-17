import CoreGraphics
import Testing
@testable import ilt3

private func display(_ id: UInt32, _ bounds: CGRect) -> Display {
    let frame = CGRect(x: bounds.minX, y: 900 - bounds.maxY, width: bounds.width, height: bounds.height)
    return Display(id: id, frame: frame, visibleFrame: frame, primaryTop: 900)
}

private let main = display(1, CGRect(x: 0, y: 30, width: 1200, height: 800))
private let left = display(2, CGRect(x: -1800, y: -200, width: 1800, height: 1000))

@Test func cyclesInPhysicalOrderAndWraps() {
    let above = display(3, CGRect(x: 0, y: -900, width: 1200, height: 900))
    let screens = [main, left, above]
    #expect(left.neighbor(.next, among: screens) == above)
    #expect(above.neighbor(.next, among: screens) == main)
    #expect(main.neighbor(.next, among: screens) == left)
    #expect(left.neighbor(.previous, among: screens) == main)
    #expect(main.neighbor(.previous, among: screens) == above)
    #expect(main.neighbor(.next, among: [main]) == nil)
    #expect(main.neighbor(.previous, among: []) == nil)
}

@Test func movesBetweenDifferentAspectRatiosAndBack() throws {
    let start = CGRect(x: 300, y: 230, width: 600, height: 400)
    let original = WindowLocation(frame: start, display: main)
    let moved = try #require(original.transferred(to: left))
    #expect(moved == CGRect(x: -1350, y: 50, width: 900, height: 500))
    #expect(WindowLocation(frame: moved, display: left).transferred(to: main) == start)
    #expect(original.transferred(to: left, scaleSize: false)
        == CGRect(x: -1200, y: 100, width: 600, height: 400))
}

@Test func adjacentRegionsShareAnEdgeAfterTransfer() throws {
    let odd = display(5, CGRect(x: 1200, y: -70, width: 1001, height: 707))
    let a = WindowLocation(frame: CGRect(x: 0, y: 30, width: 600, height: 800), display: main)
    let b = WindowLocation(frame: CGRect(x: 600, y: 30, width: 600, height: 800), display: main)
    let first = try #require(a.transferred(to: odd))
    let second = try #require(b.transferred(to: odd))
    #expect(first.maxX == second.minX)
    #expect(first.union(second) == odd.visibleFrame)
}

@Test func restoresOnOriginalReconfiguredOrRemainingScreen() {
    let frame = CGRect(x: 600, y: 30, width: 600, height: 400)
    let original = WindowLocation(frame: frame, display: main)
    let changed = display(1, CGRect(x: 1200, y: -70, width: 800, height: 600))
    #expect(original.restored(on: [main, left], fallback: left)?.frame == frame)
    #expect(original.restored(on: [left, changed], fallback: left)?.frame
        == CGRect(x: 1600, y: -70, width: 400, height: 300))
    #expect(original.restored(on: [left], fallback: left)?.frame
        == CGRect(x: -900, y: -200, width: 900, height: 500))
}
