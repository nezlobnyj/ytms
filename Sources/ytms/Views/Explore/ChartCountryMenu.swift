import SwiftUI

struct ChartCountryMenu: View {
    @Binding var country: String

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
        Menu {
            Picker("Chart region", selection: $country) {
                Text("Automatic").tag("")
                Text("Global").tag("ZZ")
                Divider()
                ForEach(Self.regions, id: \.code) { region in
                    Text(region.name).tag(region.code)
                }
            }
            .pickerStyle(.inline)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "globe")
                Text(name).lineLimit(1)
                Image(systemName: "chevron.down").font(.caption)
            }
            .padding(.horizontal, 12)
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(GlyphButtonStyle(onGlass: true))
        .accessibilityLabel("Chart region, \(name)")
        .help("Choose the region for Charts and Explore rankings")
    }
}
