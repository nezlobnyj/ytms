import SwiftUI
import YTMKit

/// Use the selected region's official playlist. Video charts are distinct from song charts.
struct RegionalChart: View {
    let title: String
    let playlistID: String?
    @State private var result: Shelf?
    @State private var failed = false
    @State private var retryCount = 0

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
                HStack(spacing: 12) {
                    Text("Couldn’t load \(title).").foregroundStyle(.secondary)
                    Button("Try Again", action: retry).controlSize(.small)
                }
            } else {
                ProgressView().controlSize(.small).task(id: "\(id)-\(retryCount)") {
                    await load(id)
                }
            }
        } else {
            Text("\(title) unavailable for this region.").foregroundStyle(.secondary)
        }
    }

    private func retry() {
        failed = false
        retryCount += 1
    }

    private func load(_ id: String) async {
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
