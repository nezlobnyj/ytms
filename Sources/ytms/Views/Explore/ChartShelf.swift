import SwiftUI
import YTMKit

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

/// Songs as a numbered chart, two across, as the design's Top songs.
struct ChartShelf: View {
    let shelf: Shelf
    let paged: Bool
    @State private var position: Int? = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(Player.self) private var player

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
                    controls(pages, current: current)
                }
            }
            if pages.count > 1 {
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 0) {
                        ForEach(pages.indices, id: \.self) { index in
                            grid(tracks, range: pages[index])
                                .containerRelativeFrame(.horizontal)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollIndicators(.never)
                .scrollTargetBehavior(ChartPaging())
                .background(HorizontalScrollLock())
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
                grid(tracks, range: tracks.indices)
            }
        }
    }

    private func controls(_ pages: [Range<Int>], current: Int) -> some View {
        let range = pages[current]
        return HStack(spacing: 8) {
            Text("\(range.lowerBound + 1)–\(range.upperBound) of \(pages.last?.upperBound ?? 0)")
                .font(.callout.monospacedDigit())
                .foregroundStyle(.secondary)
            Button("Previous page", systemImage: "chevron.left") { move(to: current - 1) }
                .disabled(current == 0)
            Button("Next page", systemImage: "chevron.right") { move(to: current + 1) }
                .disabled(current == pages.count - 1)
        }
        .labelStyle(.iconOnly)
        .buttonStyle(GlyphButtonStyle(size: 28, onGlass: true))
    }

    private func move(to index: Int) {
        withAnimation(reduceMotion ? nil : .smooth) { position = index }
    }

    private func grid(_ tracks: [Track], range: Range<Int>) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible())], spacing: 0) {
            ForEach(range, id: \.self) { index in
                let track = tracks[index]
                Button { play(track, in: tracks) } label: {
                    HStack(spacing: 6) {
                        Text(index + 1, format: .number)
                            .fontWeight(.bold)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .frame(width: 24, alignment: .trailing)
                        TrackRow(track: track)
                    }
                }
                .buttonStyle(.plain)
                .modifier(TrackActions(tracks: tracks, start: track))
            }
        }
    }

    private func play(_ track: Track, in tracks: [Track]) {
        TrackActions.play(tracks, from: track, on: player, source: shelf.title)
    }
}

/// Use the selected region's official playlist. Video charts are distinct from song charts.
struct RegionalChart: View {
    let title: String
    let playlistID: String?
    @State private var result: Shelf?
    @State private var failed = false

    static func playlistID(for title: String, in shelves: [Shelf]) -> String? {
        let prefix = title == "Trending" ? "Trending 20" : "Top 100 Songs"
        for item in shelves.flatMap(\.items) {
            if case .playlist(let card) = item, card.title.hasPrefix(prefix) { return card.browseID }
        }
        return nil
    }

    var body: some View {
        if let result {
            ChartShelf(shelf: result, paged: true)
        } else if let id = playlistID {
            if failed {
                Text("Couldn’t load \(title).").foregroundStyle(.secondary)
            } else {
                ProgressView().controlSize(.small).task(id: id) {
                    do {
                        let tracks = try await ytm.collection(id).tracks
                        try Task.checkCancellation()
                        guard !tracks.isEmpty else {
                            failed = true
                            return
                        }
                        result = Shelf(title: title, items: tracks.prefix(40).map(ShelfItem.track))
                    } catch {
                        if !Task.isCancelled { failed = true }
                    }
                }
            }
        } else {
            Text("\(title) unavailable for this region.").foregroundStyle(.secondary)
        }
    }
}
