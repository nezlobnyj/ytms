import SwiftUI
import YTMKit

struct ChartPageGrid: View {
    let tracks: [Track]
    let range: Range<Int>
    let source: String?
    @Environment(Player.self) private var player

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible())], spacing: 0) {
            ForEach(range, id: \.self) { index in
                let track = tracks[index]
                Button { play(track) } label: {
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

    private func play(_ track: Track) {
        TrackActions.play(tracks, from: track, on: player, source: source)
    }
}
