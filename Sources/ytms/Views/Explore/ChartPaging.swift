import SwiftUI

struct ChartPaging: ScrollTargetBehavior {
    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        let width = context.containerSize.width
        guard width > 0 else { return }
        let start = (context.originalTarget.rect.minX / width).rounded() * width
        let offset = Self.snap(from: start, proposed: target.rect.minX, width: width)
        target.rect.origin.x = max(0, min(offset, context.contentSize.width - width))
    }

    // SwiftUI's proposed destination includes momentum, so a short flick can also turn the page.
    static func snap(from start: CGFloat, proposed: CGFloat, width: CGFloat) -> CGFloat {
        let distance = proposed - start
        guard abs(distance) >= width / 5 else { return start }
        let pages = max(1, (abs(distance) / width).rounded())
        return start + (distance < 0 ? -pages : pages) * width
    }
}
