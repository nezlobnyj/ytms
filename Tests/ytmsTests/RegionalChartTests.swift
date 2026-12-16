import Foundation
import Testing
@testable import YTMKit
@testable import ytms

@MainActor
struct RegionalChartTests {
    @Test func oneFifthPageThreshold() {
        #expect(ChartPaging.snap(from: 800, proposed: 959, width: 800) == 800)
        #expect(ChartPaging.snap(from: 800, proposed: 960, width: 800) == 1600)
        #expect(ChartPaging.snap(from: 800, proposed: 641, width: 800) == 800)
        #expect(ChartPaging.snap(from: 800, proposed: 640, width: 800) == 0)
    }

    @Test func chartPages() {
        #expect(ChartShelf.pages(for: 0).isEmpty)
        #expect(ChartShelf.pages(for: 10) == [0..<10])
        #expect(ChartShelf.pages(for: 23) == [0..<10, 10..<20, 20..<23])
        #expect(ChartShelf.pages(for: 41) == [0..<10, 10..<20, 20..<30, 30..<40])
    }

    @Test func separateRankings() {
        let items = ["Top 100 Music Videos Ukraine", "Trending 20 Ukraine", "Top 100 Songs Ukraine"].map {
            ShelfItem.playlist(PlaylistCard(browseID: $0, title: $0, subtitle: "", thumbnails: []))
        }
        let shelves = [Shelf(title: "Charts", items: items)]
        #expect(RegionalChart.playlistID(for: "Top songs", in: shelves) == "Top 100 Songs Ukraine")
        #expect(RegionalChart.playlistID(for: "Trending", in: shelves) == "Trending 20 Ukraine")
        let videos = [Shelf(title: "Video charts", items: Array(items.prefix(2)))]
        #expect(RegionalChart.playlistID(for: "Top songs", in: videos) == nil)
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["YTMS_LIVE"] == "1"))
    func regionalTrending() async throws {
        let client = YTMClient(timeZone: .gmt)
        let charts = try await client.browse("FEmusic_charts", chartCountry: "GB")
        let id = try #require(RegionalChart.playlistID(for: "Trending", in: charts.shelves))
        let playlist = try await client.collection(id)
        #expect(playlist.title.contains("United Kingdom"))
        #expect(!playlist.tracks.isEmpty)
    }
}
