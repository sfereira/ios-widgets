import SwiftUI
import WidgetKit

struct OffsetEntry: TimelineEntry {
    let date: Date
    let configuration: OffsetConfiguration
    var shift = 0
}

struct OffsetProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> OffsetEntry {
        OffsetEntry(date: .now, configuration: OffsetConfiguration())
    }

    func snapshot(for configuration: OffsetConfiguration, in context: Context) async -> OffsetEntry {
        OffsetEntry(date: .now, configuration: configuration)
    }

    /// One entry for each minute of the next two hours. That is 12 reloads a day, well inside the system's budget.
    func timeline(for configuration: OffsetConfiguration, in context: Context) async -> Timeline<OffsetEntry> {
        let now = Date.now
        let minute = Date(timeIntervalSince1970: (now.timeIntervalSince1970 / 60).rounded(.down) * 60)
        let shift = ShiftStore.current(configuration.pair, at: now)

        var dates = [now] + (1...120).map { minute.addingTimeInterval(Double($0) * 60) }
        if let until = shift?.until { dates.append(until) }
        let entries = dates.sorted().map { date in
            let held = shift.map { date < $0.until } ?? false
            return OffsetEntry(date: date, configuration: configuration, shift: held ? shift!.hours * 60 : 0)
        }
        return Timeline(entries: entries, policy: .atEnd)
    }
}

struct OffsetWidgetView: View {
    let entry: OffsetEntry

    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    @Environment(\.showsWidgetContainerBackground) private var showsBackground

    private var face: Face { entry.configuration.face(now: entry.date, shift: entry.shift) }
    private var palette: Palette { entry.configuration.palette.palette }

    var body: some View {
        if family == .accessoryRectangular {
            LockScreenView(face: face).containerBackground(.clear, for: .widget)
        } else {
            FaceView(face: face, palette: palette, numerals: entry.configuration.numerals.numerals,
                     metrics: metrics, flat: renderingMode != .fullColor || !showsBackground)
                .overlay { controls }
                .containerBackground(for: .widget) {
                    VStack(spacing: 0) {
                        palette.tone(face.top.light).ground
                        palette.tone(face.bottom.light).ground
                    }
                }
        }
    }

    private var metrics: FaceMetrics {
        switch family {
        case .systemMedium: .medium
        case .systemLarge: .large
        default: .small
        }
    }

    /// Tap the tape to the right of the marker to look an hour ahead, to the left to look back.
    private var controls: some View {
        ZStack {
            HStack(spacing: 0) {
                step(-1, "One hour earlier")
                step(1, "One hour later")
            }
            if entry.shift != 0 {
                Button(intent: BackToNowIntent(pair: entry.configuration.pair)) {
                    ShiftPill(minutes: entry.shift, size: family == .systemLarge ? 16 : 12)
                }
                .buttonStyle(.plain)
                .transition(.scale.combined(with: .opacity))
            }
        }
        .frame(height: max(44, metrics.tape * 2))
    }

    private func step(_ hours: Int, _ label: LocalizedStringKey) -> some View {
        Button(intent: MoveIntent(pair: entry.configuration.pair, hours: hours)) {
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

struct LockScreenView: View {
    let face: Face

    var body: some View {
        VStack(spacing: 2) {
            row(face.top, note: nil)
            row(face.bottom, note: face.bottom.day == face.top.day ? nil : face.bottom.day)
        }
    }

    private func row(_ side: Side, note: String?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(side.name)
                .font(.system(size: 14, weight: .medium))
                .minimumScaleFactor(0.7)
            if let note {
                Text(note).font(.system(size: 11, weight: .medium)).opacity(0.7)
            }
            Spacer(minLength: 2)
            Text(side.digits)
                .font(.system(size: 25, weight: .bold).width(.condensed))
                .monospacedDigit()
                .contentTransition(.numericText(value: side.date.timeIntervalSince1970))
                .widgetAccentable()
                .layoutPriority(1)
            if let period = side.period {
                Text(period).font(.system(size: 10, weight: .bold))
            }
        }
        .lineLimit(1)
        .accessibilityElement(children: .combine)
    }
}

@main
struct OffsetWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "Offset", intent: OffsetConfiguration.self, provider: OffsetProvider()) {
            OffsetWidgetView(entry: $0)
        }
        .configurationDisplayName("Two Cities")
        .description("Two times and the daylight around them. Tap the tape to look ahead or back.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular])
        .contentMarginsDisabled()
    }
}

#Preview(as: .systemMedium) {
    OffsetWidget()
} timeline: {
    OffsetEntry(date: .now, configuration: OffsetConfiguration())
    OffsetEntry(date: .now, configuration: OffsetConfiguration(), shift: 60)
    OffsetEntry(date: .now, configuration: OffsetConfiguration(), shift: 240)
}
