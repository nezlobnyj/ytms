import SwiftUI
import YTMKit

/// Songs as a numbered chart, two across, as the design's Top songs.
struct ChartShelf: View {
    let shelf: Shelf
    let paged: Bool
    @State private var position: Int? = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static func pages(for count: Int) -> [Range<Int>] {
        let end = min(count, 40)
        return stride(from: 0, to: end, by: 10).map { $0..<min($0 + 10, end) }
    }

    var body: some View {
        let tracks = shelf.items.compactMap(\.track)
        let pages = paged ? Self.pages(for: tracks.count) : []
        let current = min(position ?? 0, max(0, pages.count - 1))
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .bottom) {
                if let title = shelf.title { Text(title).font(.system(size: 22, weight: .bold)) }
                if pages.count > 1 {
                    Spacer()
                    ChartPageControls(pages: pages, current: current, move: move(to:))
                }
            }
            if pages.count > 1 {
                ScrollView(.horizontal) {
                    LazyHStack(alignment: .top, spacing: 0) {
                        ForEach(pages.indices, id: \.self) { index in
                            ChartPageGrid(tracks: tracks, range: pages[index], source: shelf.title)
                                .containerRelativeFrame(.horizontal)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollIndicators(.never)
                .scrollTargetBehavior(ChartPaging())
                .background(ChartScrollLock())
                .scrollPosition(id: $position, anchor: .center)
                .focusable()
                .onKeyPress(keys: [.leftArrow, .rightArrow]) { key in
                    guard key.modifiers.isEmpty else { return .ignored }
                    let next = current + (key.key == .rightArrow ? 1 : -1)
                    guard pages.indices.contains(next) else { return .ignored }
                    move(to: next)
                    return .handled
                }
            } else {
                ChartPageGrid(tracks: tracks, range: tracks.indices, source: shelf.title)
            }
        }
    }

    private func move(to index: Int) {
        withAnimation(reduceMotion ? nil : .smooth) { position = index }
    }
}
