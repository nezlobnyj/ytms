import Testing
@testable import YTMKit
@testable import ytms

@MainActor
struct HomeShelfTests {
    @Test func groupsKeepPartialColumns() {
        #expect(HomeShelf.groups(count: 0, rows: 1).isEmpty)
        #expect(HomeShelf.groups(count: 10, rows: 1).count == 10)
        #expect(HomeShelf.groups(count: 21, rows: 1).count == 20)
        let songs = HomeShelf.groups(count: 20, rows: 3)
        #expect(songs.last == 18..<20)
        #expect(Array(songs.joined()) == Array(0..<20))
    }

    @Test func seeAllRoutes() {
        #expect(HomeShelf.destination(for: nil) == nil)
        #expect(HomeShelf.destination(for: SeeAll(browseID: "VL123", params: nil)) == .collection("VL123"))
        let releases = SeeAll(browseID: "FEmusic_new_releases", params: "more")
        #expect(HomeShelf.destination(for: releases) == .browse(releases.browseID, params: "more"))
        #expect(HomeShelf.destination(for: SeeAll(browseID: "FEmusic_home", params: nil)) == nil)
    }
}
