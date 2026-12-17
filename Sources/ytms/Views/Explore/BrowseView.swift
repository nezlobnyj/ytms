import SwiftUI
import YTMKit

/// Explore, and the pages its buttons open (New releases, Charts, Moods & genres, one mood or
/// genre), as in the design: a heading, Explore's own buttons in one row, songs as a numbered
/// chart two across, moods and genres as coloured chips, everything else as shelves.
struct BrowseView: View {
    let browseID: String
    var params: String?
    /// The heading, where the page has none of its own (Explore).
    var title: String?
    @AppStorage("chartCountry") private var chartCountry = ""
    private var isExplore: Bool { browseID == "FEmusic_explore" }
    private var isCharts: Bool { browseID == "FEmusic_charts" }
    private var chartSelection: String? {
        isCharts && !chartCountry.isEmpty ? chartCountry : nil
    }
    @State private var charts: BrowsePage?
    @State private var chartsFailed = false
    @State private var chartsRetry = 0
    @State private var page: BrowsePage?
    @State private var error: String?
    @State private var columns = 6

    var body: some View {
        SteadyScrollView {
            // Not lazy: a page of a few shelves, as Search's.
            VStack(alignment: .leading, spacing: 24) {
                if let heading = title ?? page?.title ?? (isCharts ? "Charts" : nil) {
                    HStack {
                        Text(heading).font(.system(size: 28, weight: .heavy))
                        if isExplore || isCharts {
                            Spacer()
                            ChartCountryMenu(country: $chartCountry)
                        }
                    }
                }
                if chartsFailed && isExplore && !chartCountry.isEmpty {
                    HStack(spacing: 12) {
                        Text("Couldn’t load regional charts.").foregroundStyle(.secondary)
                        Button("Try Again") { chartsRetry += 1 }.controlSize(.small)
                    }
                }
                ForEach(page?.shelves ?? []) { shelf in
                    VStack(alignment: .leading) {
                        switch shelf.look(on: browseID) {
                        case .buttons: ButtonShelf(shelf: shelf)
                        case .chart(true) where !chartCountry.isEmpty:
                            if let charts, let title = shelf.title {
                                let id = RegionalChart.playlistID(for: title, in: charts.shelves)
                                RegionalChart(title: title, playlistID: id).id(id)
                            } else if !chartsFailed {
                                ProgressView().controlSize(.small)
                            }
                        case .chart(let paged): ChartShelf(shelf: shelf, paged: paged)
                        case .cards: ShelfView(shelf: shelf, columns: columns)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)   // the width a lazy stack took: the columns go by it
            .padding(.horizontal, 4)
            .padding(.bottom, 24)
        }
        .shelfColumns($columns)
        .pageStatus {
            if let error {
                ContentUnavailableView("Couldn't load this page", systemImage: "wifi.exclamationmark",
                                       description: Text(error))
            } else if page == nil {
                ProgressView()
            } else if page?.shelves.isEmpty == true {
                ContentUnavailableView("Nothing here yet", systemImage: "music.note")
            }
        }
        .task(id: [browseID, params, chartSelection]) { await load() }
        .task(id: isExplore ? "\(chartCountry)-\(chartsRetry)" : nil) {
            await loadCharts()
        }
    }

    private func loadCharts() async {
        charts = nil
        chartsFailed = false
        guard isExplore, !chartCountry.isEmpty else { return }
        do {
            let result = try await ytm.browse("FEmusic_charts", chartCountry: chartCountry)
            try Task.checkCancellation()
            charts = result
        } catch {
            if !Task.isCancelled { chartsFailed = true }
        }
    }

    private func load() async {
        page = nil
        error = nil
        do {
            let result = try await ytm.browse(browseID, params: params, chartCountry: chartSelection)
            guard !Task.isCancelled else { return }
            page = result
        } catch {
            guard !Task.isCancelled else { return }
            self.error = error.localizedDescription
        }
    }
}

private extension Shelf {
    enum Look { case buttons, chart(paged: Bool), cards }

    /// Buttons as chips, songs as a chart; videos, albums and the rest as cards.
    func look(on browseID: String) -> Look {
        if items.allSatisfy({ $0.button != nil }) { return .buttons }
        let tracks = items.compactMap(\.track)
        guard tracks.count == items.count else { return .cards }
        if browseID == "FEmusic_explore", title == "Top songs" || title == "Trending" {
            return .chart(paged: true)
        }
        return tracks.allSatisfy(\.isVideo) ? .cards : .chart(paged: false)
    }
}
