import AppKit

/// Let AppKit scroll the country list inside the window instead of using the whole screen.
final class RegionMenuBounds: NSObject, NSMenuDelegate {
    let frame: CGRect

    init(frame: CGRect) { self.frame = frame }

    func confinementRect(for menu: NSMenu, on screen: NSScreen?) -> NSRect {
        frame.intersection(screen?.visibleFrame ?? frame).insetBy(dx: 16, dy: 16)
    }
}
