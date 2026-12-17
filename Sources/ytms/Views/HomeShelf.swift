import SwiftUI
import YTMKit

/// A horizontal strip of cards, or columns of three songs for Quick picks.
struct HomeShelf: View {
    let shelf: Shelf
    let eyebrow: String?
    let columns: Int
    var cardsOnly = false
    @Environment(Player.self) private var player
    @Environment(\.playOrigin) private var origin
    @Environment(\.page) private var page
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var position: Int? = 0

    static func groups(count: Int, rows: Int) -> [Range<Int>] {
        let end = min(20, count)
        return stride(from: 0, to: end, by: rows).map { $0..<min($0 + rows, end) }
    }

    static func destination(for link: SeeAll?) -> SidebarItem? {
        guard let link else { return nil }
        let id = link.browseID
        if id.hasPrefix("VL") { return .collection(id) }
        if id.hasPrefix("FEmusic_"), id != "FEmusic_home" { return .browse(id, params: link.params) }
        return nil
    }

    var body: some View {
        let tracks = shelf.items.compactMap(\.track)
        let onlyTracks = !cardsOnly && !tracks.isEmpty && tracks.count == shelf.items.count
        let videos = onlyTracks && tracks.allSatisfy(\.isVideo)
        let songs = onlyTracks && !videos
        let mixes = !cardsOnly && shelf.isMixShelf
        let cardColumns = videos ? ShelfView.wideColumns(of: columns) : columns
        let visible = songs ? 3 : (mixes ? max(2, columns - 1) : cardColumns)
        let rows = songs ? 3 : 1
        let groups = Self.groups(count: shelf.items.count, rows: rows)
        let last = max(0, groups.count - visible)
        let spacing: CGFloat = mixes || songs ? 16 : 18
        VStack(alignment: .leading, spacing: songs ? 6 : 12) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 0) {
                    if let eyebrow {
                        Text(eyebrow).font(.callout).textCase(.uppercase).kerning(0.7).foregroundStyle(.secondary)
                    }
                    if let title = shelf.title { Text(title).font(.system(size: 22, weight: .bold)) }
                }
                Spacer()
                if songs {
                    Button("Play All", systemImage: "play.fill") {
                        player.play(tracks.map(QueueItem.init), from: shelf.title, recording: origin)
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                }
                if let destination = Self.destination(for: shelf.seeAll) {
                    Button { page?.wrappedValue = destination } label: {
                        Text("See all").font(.callout.weight(.semibold)).padding(.horizontal, 12)
                    }
                    .buttonStyle(GlyphButtonStyle(size: 28, onGlass: true))
                }
                if last > 0 {
                    controls(visible: visible, last: last)
                }
            }
            .controlSize(.small)
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: spacing) {
                    ForEach(groups.indices, id: \.self) { group in
                        VStack(spacing: 0) {
                            ForEach(groups[group], id: \.self) { index in
                                cell(shelf.items[index], tracks: tracks, songs: songs, mixes: mixes, videos: videos)
                            }
                        }
                        .containerRelativeFrame(.horizontal, count: visible, spacing: spacing)
                    }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, 0, for: .scrollContent)
            .scrollIndicators(.never)
            .onChange(of: last) { if (position ?? 0) > last { position = last } }
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $position, anchor: .leading)
            .background { if last > 0 { HorizontalScrollLock() } }
            .focusable(last > 0)
            .onKeyPress(keys: [.leftArrow, .rightArrow]) { key in
                guard key.modifiers.isEmpty, last > 0 else { return .ignored }
                move(key.key == .rightArrow ? visible : -visible, last: last)
                return .handled
            }
        }
    }

    private func controls(visible: Int, last: Int) -> some View {
        HStack(spacing: 8) {
            Button("Previous items", systemImage: "chevron.left") { move(-visible, last: last) }
                .disabled((position ?? 0) <= 0)
            Button("Next items", systemImage: "chevron.right") { move(visible, last: last) }
                .disabled((position ?? 0) >= last)
        }
        .labelStyle(.iconOnly)
        .buttonStyle(GlyphButtonStyle(size: 28, onGlass: true))
    }

    private func move(_ amount: Int, last: Int) {
        let next = min(last, max(0, min(position ?? 0, last) + amount))
        withAnimation(reduceMotion ? nil : .smooth) { position = next }
    }

    @ViewBuilder
    private func cell(_ item: ShelfItem, tracks: [Track], songs: Bool, mixes: Bool, videos: Bool) -> some View {
        if let track = item.track {
            Button {
                TrackActions.playRadio(from: track, on: player)
            } label: {
                if songs {
                    TrackRow(track: track).frame(height: 52)
                } else {
                    CardView(item: item, aspectRatio: videos ? 16 / 9 : 1)
                }
            }
            .buttonStyle(.plain)
            .modifier(TrackActions(tracks: tracks, start: track))
        } else if mixes {
            PageLink(item: item) { MixCard(item: item) }
        } else {
            PageLink(item: item) { CardView(item: item) }
        }
    }
}
