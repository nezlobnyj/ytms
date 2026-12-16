import AppKit
import SwiftUI

struct ChartCountryMenu: View {
    @Binding var country: String
    @State private var anchor = MenuAnchor()

    // Country tokens offered by YouTube Music's Charts selector.
    private static let chartRegions = """
    GB AR AU AT BE BO BR CA CL CO CR CZ DK DO EC EG SV EE FI FR DE GT HN HK HU IS IN ID IE IL IT JP KE LU MY MX NL
    NZ NI NG NO PA PY PE PH PL PT RO RU SA RS SG ZA KR ES SE CH TW TZ TH TR UG UA AE US UY VN ZW
    """.split(whereSeparator: \.isWhitespace).map(String.init)

    private static let regions = chartRegions.map { code in
        (code: code, name: Locale.current.localizedString(forRegionCode: code) ?? code)
    }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }

    private var name: String {
        switch country {
        case "": String(localized: "Automatic")
        case "ZZ": String(localized: "Global")
        default: Locale.current.localizedString(forRegionCode: country) ?? country
        }
    }

    var body: some View {
        Button(action: showMenu) {
            HStack(spacing: 6) {
                Image(systemName: "globe")
                Text(name).lineLimit(1)
                Image(systemName: "chevron.down").font(.caption)
            }
            .padding(.horizontal, 12)
        }
        .buttonStyle(GlyphButtonStyle(onGlass: true))
        .background { MenuAnchorView(anchor: anchor) }
        .accessibilityLabel("Chart region, \(name)")
        .help("Choose the region for Charts and Explore rankings")
    }

    private func showMenu() {
        guard let view = anchor.view, let window = view.window else { return }
        let menu = NSMenu()
        func add(_ code: String, _ title: String) {
            menu.addItem(ActionMenuItem(title, checked: country == code) { country = code })
        }
        menu.addItem(.sectionHeader(title: String(localized: "Chart region")))
        add("", String(localized: "Automatic"))
        add("ZZ", String(localized: "Global"))
        menu.addItem(.separator())
        for region in Self.regions { add(region.code, region.name) }

        let delegate = RegionMenuBounds(frame: window.frame)
        menu.delegate = delegate
        let below = view.isFlipped ? view.bounds.maxY + 6 : view.bounds.minY - 6
        let point = NSPoint(x: view.bounds.maxX - menu.size.width, y: below)
        _ = withExtendedLifetime(delegate) {
            menu.popUp(positioning: nil, at: point, in: view)
        }
    }
}

/// Let AppKit scroll the country list inside the window instead of using the whole screen.
private final class RegionMenuBounds: NSObject, NSMenuDelegate {
    let frame: CGRect

    init(frame: CGRect) { self.frame = frame }

    func confinementRect(for menu: NSMenu, on screen: NSScreen?) -> NSRect {
        frame.intersection(screen?.visibleFrame ?? frame).insetBy(dx: 16, dy: 16)
    }
}
