import SwiftUI
import YTMKit

/// Songs as a numbered chart, two across, as the design's Top songs.
struct ChartShelf: View {
    let shelf: Shelf
    let folds: Bool
    @State private var expanded = false
    @Environment(Player.self) private var player

    var body: some View {
        let tracks = shelf.items.compactMap(\.track)
        let visible = tracks.prefix(folds ? (expanded ? 40 : 10) : tracks.count)
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .bottom) {
                if let title = shelf.title { Text(title).font(.system(size: 22, weight: .bold)) }
                if folds && tracks.count > 10 {
                    Spacer()
                    Button {
                        withAnimation(.smooth) { expanded.toggle() }
                    } label: {
                        Text(expanded ? "Show less" : "Show more")
                            .font(.callout.weight(.semibold))
                            .padding(.horizontal, 12)
                    }
                    .buttonStyle(GlyphButtonStyle(size: 28, onGlass: true))
                }
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible())], spacing: 0) {
                ForEach(Array(visible.enumerated()), id: \.element.id) { n, track in
                    Button { play(track, in: tracks) } label: {
                        HStack(spacing: 6) {
                            Text(n + 1, format: .number)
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
            ChartShelf(shelf: result, folds: true)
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
