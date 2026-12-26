import SwiftUI
import TimeTrackerCore

enum ReportTimeZone {
    static let key = "reportTimeZoneIdentifier"

    static func calendar(for identifier: String, system: TimeZone = .current) -> ReportCalendar {
        ReportCalendar(timeZone: TimeZone(identifier: identifier) ?? system)
    }
}

struct ReportTimeZonePicker: View {
    @Binding var identifier: String
    private static let zones = (Set(TimeZone.knownTimeZoneIdentifiers).union(["UTC"])).sorted()

    var body: some View {
        let selection = Binding(
            get: { TimeZone(identifier: identifier) == nil ? "" : identifier },
            set: { identifier = $0 }
        )
        Picker(selection: selection) {
            Text("System time zone").tag("")
            if !selection.wrappedValue.isEmpty && !Self.zones.contains(identifier) {
                Text(identifier).tag(identifier)
            }
            ForEach(Self.zones, id: \.self) { zone in
                Text(zone.replacingOccurrences(of: "_", with: " ")).tag(zone)
            }
        } label: {
            Text("Report time zone").typeRole(.body).foregroundStyle(Color.textPrimary)
        }
        .pickerStyle(.menu)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
