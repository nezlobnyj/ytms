import SwiftUI

struct ChartPageControls: View {
    let pages: [Range<Int>]
    let current: Int
    let move: (Int) -> Void

    var body: some View {
        let range = pages[current]
        HStack(spacing: 8) {
            Text("\(range.lowerBound + 1)–\(range.upperBound) of \(pages.last?.upperBound ?? 0)")
                .font(.callout.monospacedDigit())
                .foregroundStyle(.secondary)
            Button("Previous page", systemImage: "chevron.left") { move(current - 1) }
                .disabled(current == 0)
            Button("Next page", systemImage: "chevron.right") { move(current + 1) }
                .disabled(current == pages.count - 1)
        }
        .labelStyle(.iconOnly)
        .buttonStyle(GlyphButtonStyle(size: 28, onGlass: true))
    }
}
