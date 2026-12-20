import SwiftUI
import WidgetKit

struct HomeWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: HomeWidgetSnapshot?
    let isStale: Bool
}

struct HomeWidgetProvider: TimelineProvider {
    static let placeholder = HomeWidgetSnapshot(
        bg: "112",
        unit: "mg/dL",
        glucose: 112,
        direction: "→",
        change: "+2",
        glucoseDate: Date(),
        loopDate: Date(),
        iob: 1.25,
        cob: 20,
        highGlucose: 180,
        lowGlucose: 70
    )

    func placeholder(in _: Context) -> HomeWidgetEntry {
        HomeWidgetEntry(date: Date(), snapshot: Self.placeholder, isStale: false)
    }

    func getSnapshot(in context: Context, completion: @escaping (HomeWidgetEntry) -> Void) {
        let snapshot = context.isPreview ? Self.placeholder : HomeWidgetSnapshot.load()
        completion(Self.entry(for: snapshot, at: Date()))
    }

    func getTimeline(in _: Context, completion: @escaping (Timeline<HomeWidgetEntry>) -> Void) {
        let now = Date()
        let snapshot = HomeWidgetSnapshot.load()
        var entries = [Self.entry(for: snapshot, at: now)]
        if let snapshot {
            // Redraw as stale on its own if the app stops sending readings.
            let staleDate = snapshot.glucoseDate.addingTimeInterval(HomeWidgetSnapshot.staleAfter)
            if staleDate > now {
                entries.append(HomeWidgetEntry(date: staleDate, snapshot: snapshot, isStale: true))
            }
        }
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(30 * 60))))
    }

    static func entry(for snapshot: HomeWidgetSnapshot?, at date: Date) -> HomeWidgetEntry {
        let isStale = snapshot.map { date.timeIntervalSince($0.glucoseDate) >= HomeWidgetSnapshot.staleAfter } ?? true
        return HomeWidgetEntry(date: date, snapshot: snapshot, isStale: isStale)
    }
}

struct HomeWidgetView: View {
    @Environment(\.widgetFamily) private var family

    let entry: HomeWidgetEntry

    var body: some View {
        Group {
            if let snapshot = entry.snapshot {
                switch family {
                case .accessoryInline: inline(snapshot)
                case .accessoryCircular: circular(snapshot)
                case .accessoryRectangular: rectangular(snapshot)
                case .systemMedium: medium(snapshot)
                default: small(snapshot)
                }
            } else {
                Text(verbatim: "Open Trio")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .containerBackground(.background, for: .widget)
    }

    // MARK: - Families

    private func small(_ snapshot: HomeWidgetSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            glucoseLine(snapshot, size: 40)
            Text(verbatim: "\(snapshot.change) \(snapshot.unit)")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
            Text(verbatim: "IOB \(Self.insulin(snapshot.iob))")
            Text(verbatim: "COB \(Self.carbs(snapshot.cob))")
            loopLine(snapshot)
        }
        .font(.footnote.weight(.medium))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func medium(_ snapshot: HomeWidgetSnapshot) -> some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                glucoseLine(snapshot, size: 48)
                Text(verbatim: "\(snapshot.change) \(snapshot.unit)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                HStack(spacing: 4) {
                    Text(verbatim: "Reading")
                    Text(snapshot.glucoseDate, style: .time)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: "IOB \(Self.insulin(snapshot.iob))")
                Text(verbatim: "COB \(Self.carbs(snapshot.cob))")
                loopLine(snapshot)
            }
            .font(.subheadline.weight(.medium))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func circular(_ snapshot: HomeWidgetSnapshot) -> some View {
        VStack(spacing: 0) {
            Text(verbatim: snapshot.bg)
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .minimumScaleFactor(0.6)
                .strikethrough(entry.isStale)
            Text(verbatim: snapshot.direction ?? "")
                .font(.caption.weight(.semibold))
        }
        .widgetAccentable()
    }

    private func rectangular(_ snapshot: HomeWidgetSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(verbatim: "\(snapshot.bg) \(snapshot.direction ?? "") \(snapshot.change)")
                .font(.headline)
                .strikethrough(entry.isStale)
                .widgetAccentable()
            Text(verbatim: "IOB \(Self.insulin(snapshot.iob))  COB \(Self.carbs(snapshot.cob))")
                .font(.caption)
            loopLine(snapshot)
                .font(.caption)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func inline(_ snapshot: HomeWidgetSnapshot) -> some View {
        Text(
            verbatim: "\(snapshot.bg) \(snapshot.direction ?? "") \(snapshot.change) · IOB \(Self.insulin(snapshot.iob))"
        )
    }

    // MARK: - Pieces

    private func glucoseLine(_ snapshot: HomeWidgetSnapshot, size: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(verbatim: snapshot.bg)
                .font(.system(size: size, weight: .semibold, design: .rounded))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .strikethrough(entry.isStale)
            Text(verbatim: snapshot.direction ?? "")
                .font(.system(size: size * 0.6, weight: .semibold))
        }
        .foregroundStyle(glucoseColor(snapshot))
    }

    private func loopLine(_ snapshot: HomeWidgetSnapshot) -> some View {
        HStack(spacing: 4) {
            Text(verbatim: "Loop")
            if let loopDate = snapshot.loopDate {
                Text(loopDate, style: .time)
            } else {
                Text(verbatim: "--")
            }
        }
        .foregroundStyle(.secondary)
    }

    private func glucoseColor(_ snapshot: HomeWidgetSnapshot) -> Color {
        guard !entry.isStale, let glucose = snapshot.glucose else { return .secondary }
        if glucose < snapshot.lowGlucose { return .red }
        if glucose > snapshot.highGlucose { return .orange }
        return .green
    }

    private static func insulin(_ value: Decimal) -> String {
        String(format: "%.2f U", NSDecimalNumber(decimal: value).doubleValue)
    }

    private static func carbs(_ value: Decimal) -> String {
        String(format: "%.0f g", NSDecimalNumber(decimal: value).doubleValue)
    }
}

struct TrioHomeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: HomeWidgetSnapshot.kind, provider: HomeWidgetProvider()) { entry in
            HomeWidgetView(entry: entry)
        }
        .configurationDisplayName(Text(verbatim: "Trio"))
        .description(Text(verbatim: "Glucose, trend, IOB, COB and last loop time."))
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline
        ])
    }
}
