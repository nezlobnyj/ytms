import AppKit
import SwiftUI

/// Keep the enclosing page still during a horizontal trackpad gesture.
struct HorizontalScrollLock: NSViewRepresentable {
    func makeNSView(context: Context) -> Monitor { Monitor() }
    func updateNSView(_ view: Monitor, context: Context) {}

    final class Monitor: NSView {
        private var monitor: Any?
        private var gesture = Gesture()

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
            gesture = Gesture()
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
                guard let self, let window = self.window, event.window === window,
                      event.hasPreciseScrollingDeltas else { return event }
                let starting = event.phase == .began || event.phase == .mayBegin
                let inside = starting && self.visibleRect.contains(self.convert(event.locationInWindow, from: nil))
                return self.gesture.filter(event, inside: inside)
            }
        }
    }

    struct Gesture {
        private var pending = false
        private var locked = false

        mutating func filter(_ event: NSEvent, inside: Bool) -> NSEvent {
            let phase = event.phase
            let momentum = event.momentumPhase
            guard !phase.isEmpty || !momentum.isEmpty else { return event }
            if phase == .began || phase == .mayBegin {
                pending = inside
                locked = false
            }
            if pending, event.scrollingDeltaX != 0 || event.scrollingDeltaY != 0 {
                locked = abs(event.scrollingDeltaX) > abs(event.scrollingDeltaY)
                pending = false
            }
            // Finger-up can be followed by momentum. A new gesture always decides its own axis.
            defer {
                if phase == .ended { pending = false }
                if phase == .cancelled || momentum == .ended || momentum == .cancelled { self = Gesture() }
            }
            guard locked, event.scrollingDeltaY != 0, let copy = event.cgEvent?.copy() else { return event }
            copy.setIntegerValueField(.scrollWheelEventDeltaAxis1, value: 0)
            copy.setIntegerValueField(.scrollWheelEventFixedPtDeltaAxis1, value: 0)
            copy.setIntegerValueField(.scrollWheelEventPointDeltaAxis1, value: 0)
            copy.setIntegerValueField(.scrollWheelEventAcceleratedDeltaAxis1, value: 0)
            copy.setIntegerValueField(.scrollWheelEventRawDeltaAxis1, value: 0)
            return NSEvent(cgEvent: copy) ?? event
        }
    }
}
