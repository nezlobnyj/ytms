import AppKit
import Testing
@testable import ytms

struct HorizontalScrollLockTests {
    private func scroll(_ x: Int32, _ y: Int32, phase: CGScrollPhase? = nil, momentum: Int64 = 0) throws -> NSEvent {
        let event = try #require(CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2,
                                         wheel1: y, wheel2: x, wheel3: 0))
        event.setIntegerValueField(.scrollWheelEventScrollPhase, value: Int64(phase?.rawValue ?? 0))
        event.setIntegerValueField(.scrollWheelEventMomentumPhase, value: momentum)
        return try #require(NSEvent(cgEvent: event))
    }

    @Test func horizontalThroughMomentum() throws {
        var gesture = HorizontalScrollLock.Gesture()
        _ = gesture.filter(try scroll(0, 0, phase: .began), inside: true)
        let start = gesture.filter(try scroll(20, 5, phase: .changed), inside: true)
        #expect(start.scrollingDeltaX == 20)
        #expect(start.scrollingDeltaY == 0)
        #expect(start.phase == .changed)
        let drift = gesture.filter(try scroll(1, 30, phase: .changed), inside: false)
        #expect(drift.scrollingDeltaY == 0)
        _ = gesture.filter(try scroll(0, 0, phase: .ended), inside: false)
        let coast = gesture.filter(try scroll(5, 10, momentum: 1), inside: false)
        #expect(coast.momentumPhase == .began)
        #expect(coast.scrollingDeltaY == 0)
        let next = gesture.filter(try scroll(2, 16, phase: .began), inside: true)
        #expect(next.scrollingDeltaY == 16)
    }

    @Test func outsideAndVerticalStartsStayUnlocked() throws {
        var gesture = HorizontalScrollLock.Gesture()
        for inside in [false, true] {
            _ = gesture.filter(try scroll(inside ? 1 : 20, 5, phase: .began), inside: inside)
            let event = gesture.filter(try scroll(20, 7, phase: .changed), inside: true)
            #expect(event.scrollingDeltaY == 7)
        }
    }
}
