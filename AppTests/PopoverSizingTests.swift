import CoreGraphics
import Testing
@testable import TimeTracker

struct PopoverSizingTests {
    /// Heights measured on the running app: idle 216, running 388, running with a two-line title 444.
    private let idle = CGSize(width: 340, height: 216)
    private let running = CGSize(width: 340, height: 388)
    private let runningWithTitle = CGSize(width: 340, height: 444)
    private let start = CGRect(x: 2093, y: 831, width: 340, height: 216)

    @Test func windowAlreadyMatchingTheContentNeedsNoChange() {
        #expect(PopoverSizing.frame(forContent: idle, currentFrame: start) == nil)
    }

    @Test func runningGrowsTheWindowDownwardKeepingTheTopEdge() {
        let frame = PopoverSizing.frame(forContent: running, currentFrame: start)
        #expect(frame == CGRect(x: 2093, y: 831 + 216 - 388, width: 340, height: 388))
        #expect(frame?.maxY == start.maxY)
    }

    @Test func titleAndLongNoteMakeTheWindowTaller() throws {
        let current = try #require(PopoverSizing.frame(forContent: running, currentFrame: start))
        let frame = PopoverSizing.frame(forContent: runningWithTitle, currentFrame: current)
        #expect(frame?.height == 444)
        #expect(frame?.maxY == start.maxY)
    }

    @Test func stopShrinksTheWindowBackToTheContent() {
        let tall = CGRect(x: 2020, y: 603, width: 340, height: 444)
        let frame = PopoverSizing.frame(forContent: idle, currentFrame: tall)
        #expect(frame == CGRect(x: 2020, y: 603 + 444 - 216, width: 340, height: 216))
        #expect(frame?.maxY == tall.maxY)
    }

    @Test func idleRunningStopEndsAtTheFirstIdleHeight() {
        var window = start
        for content in [running, runningWithTitle, idle] {
            if let next = PopoverSizing.frame(forContent: content, currentFrame: window) { window = next }
            #expect(window.height == content.height)
        }
        #expect(window.height == start.height)
        #expect(window.maxY == start.maxY)
    }

    @Test func emptyOrInvalidContentIsIgnored() {
        #expect(PopoverSizing.frame(forContent: .zero, currentFrame: start) == nil)
        #expect(PopoverSizing.frame(forContent: CGSize(width: 340, height: CGFloat.nan), currentFrame: start) == nil)
    }
}
