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
