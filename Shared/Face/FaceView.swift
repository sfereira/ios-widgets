import SwiftUI
import WidgetKit

struct FaceMetrics {
    var tape: CGFloat
    var hoursAcross: Double
    /// Hours between numbered marks. Zero leaves the numbers out.
    var numberEvery: Int
    var numeral: CGFloat
    var label: CGFloat
    var side: CGFloat
    /// Space between the outer edge and the city's name.
    var topInset: CGFloat
    var bottomInset: CGFloat
    /// The name sits over the numerals; otherwise beside them.
    var stacked = true
    var poster = false

    static let small = FaceMetrics(tape: 14, hoursAcross: 12, numberEvery: 0, numeral: 44, label: 11,
                                   side: 15, topInset: 12, bottomInset: 12)
    static let medium = FaceMetrics(tape: 25, hoursAcross: 18, numberEvery: 3, numeral: 54, label: 14,
                                    side: 18, topInset: 0, bottomInset: 0, stacked: false)
    static let large = FaceMetrics(tape: 42, hoursAcross: 14, numberEvery: 2, numeral: 112, label: 18,
                                   side: 20, topInset: 17, bottomInset: 17, poster: true)
}

enum Slot: String, Identifiable {
    case top, bottom
    var id: String { rawValue }
}

/// Two bands that meet in the middle, where each city's 24-hour tape slides past one shared "now".
struct FaceView: View {
    let face: Face
    let palette: Palette
    let numerals: Numerals
    let metrics: FaceMetrics
    /// Draw for a background the system supplies: tinted, clear and StandBy.
    var flat = false
    /// Off while a finger moves the tape, so that it stays under the finger.
    var animated = true
    var onPick: ((Slot) -> Void)?

    var body: some View {
        GeometryReader { geo in
            ZStack {
                VStack(spacing: 0) {
                    half(face.top, .top, width: geo.size.width)
                    half(face.bottom, .bottom, width: geo.size.width)
                }
                Rectangle()
                    .fill(flat ? Color.white : palette.marker)
                    .frame(width: metrics.poster ? 4 : 3, height: metrics.tape * 2)
                    .widgetAccentable()
                    .accessibilityHidden(true)
            }
        }
        .animation(animated ? .spring(duration: 0.7, bounce: 0.18) : nil, value: face.date)
    }

    private func tone(_ light: Light) -> Palette.Tone {
        flat ? Palette.Tone(0x000000, 0xFFFFFF) : palette.tone(light)
    }

    private func half(_ side: Side, _ slot: Slot, width: CGFloat) -> some View {
        let isTop = slot == .top
        return VStack(spacing: 0) {
            if !isTop { tape(side, slot, width: width) }
            content(side, slot)
                .padding(.horizontal, metrics.side)
                .padding(.top, isTop ? metrics.topInset : 0)
                .padding(.bottom, isTop ? 0 : metrics.bottomInset)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            if isTop { tape(side, slot, width: width) }
        }
        .foregroundStyle(tone(side.light).ink)
        .background(flat ? Color.clear : tone(side.light).ground)
    }

    private func tape(_ side: Side, _ slot: Slot, width: CGFloat) -> some View {
        TapeView(side: side, isTop: slot == .top, palette: palette, metrics: metrics,
                 twelveHour: face.twelveHour, flat: flat, width: width)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private func content(_ side: Side, _ slot: Slot) -> some View {
        if metrics.stacked {
            VStack(spacing: 0) {
                if slot == .top {
                    caption(side, slot)
                    time(side).frame(maxHeight: .infinity)
                } else {
                    time(side).frame(maxHeight: .infinity)
                    caption(side, slot)
                }
            }
        } else {
            HStack(spacing: 12) {
                time(side).layoutPriority(1)
                VStack(alignment: .trailing, spacing: 1) {
                    name(side, slot)
                    note(side, slot)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }

    private func time(_ side: Side) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: metrics.numeral * 0.06) {
            Text(side.digits)
                .font(numerals.font(size: metrics.numeral, poster: metrics.poster))
                .monospacedDigit()
                .contentTransition(.numericText(value: side.date.timeIntervalSince1970))
                .widgetAccentable()
            if let period = side.period {
                Text(period)
                    .font(.system(size: max(11, metrics.numeral * 0.2), weight: .bold))
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: metrics.stacked ? .infinity : nil, alignment: .leading)
        // Only the height of the digits themselves, without the font's line spacing.
        .frame(height: metrics.numeral * 0.72)
        .accessibilityElement(children: .combine)
    }

    private func caption(_ side: Side, _ slot: Slot) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            name(side, slot)
            Spacer(minLength: 0)
            note(side, slot).layoutPriority(1)
        }
    }

    @ViewBuilder
    private func name(_ side: Side, _ slot: Slot) -> some View {
        let text = Text(side.name)
            .font(.system(size: metrics.label, weight: .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.75)
        if let onPick {
            Button { onPick(slot) } label: {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    text
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: metrics.label * 0.6, weight: .bold))
                        .opacity(0.7)
                }
                .padding(.vertical, 10)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Changes this city")
        } else {
            text
        }
    }

    private func note(_ side: Side, _ slot: Slot) -> some View {
        Text(slot == .top ? side.day : note(for: side))
            .font(.system(size: metrics.label, weight: .medium))
            .lineLimit(1)
            .opacity(0.78)
            .contentTransition(.numericText())
    }

    /// The bottom city's weekday matters only when it is not the top city's.
    private func note(for side: Side) -> String {
        side.day == face.top.day ? face.gap : "\(side.day) \(face.gap)"
    }
}

/// A strip of one city's hours, coloured by its daylight, centred on now.
struct TapeView: View {
    let side: Side
    let isTop: Bool
    let palette: Palette
    let metrics: FaceMetrics
    let twelveHour: Bool
    let flat: Bool
    let width: CGFloat

    private var hourWidth: CGFloat { width / metrics.hoursAcross }
    private var seam: Alignment { isTop ? .bottom : .top }

    private func x(_ date: Date) -> CGFloat {
        CGFloat(date.timeIntervalSince(side.date) / 3600) * hourWidth
    }

    var body: some View {
        ZStack(alignment: seam) {
            Color.clear
            ForEach(side.spans.filter(isVisible)) { span in
                fill(span.light)
                    // A hair wider, so that no seam shows between neighbours.
                    .frame(width: x(span.end) - x(span.start) + 0.5, height: metrics.tape)
                    .offset(x: (x(span.start) + x(span.end)) / 2)
            }
            ForEach(side.hours(reach: metrics.hoursAcross / 2 + 1)) { hour in
                mark(hour).offset(x: x(hour.date))
            }
        }
        .frame(width: width, height: metrics.tape)
        .clipped()
    }

    private func isVisible(_ span: Sun.Span) -> Bool {
        x(span.end) > -width && x(span.start) < width
    }

    private func fill(_ light: Light) -> Color {
        guard flat else { return palette.tone(light).ground }
        return .white.opacity(light == .day ? 0.3 : light == .low ? 0.17 : 0.06)
    }

    private func mark(_ hour: Side.Hour) -> some View {
        let numbered = metrics.numberEvery > 0
        let major = hour.hour % (numbered ? metrics.numberEvery : 6) == 0
        let length = metrics.tape * (numbered ? (major ? 0.36 : 0.2) : (major ? 0.62 : 0.34))
        let ink = flat ? Color.white : palette.tone(Sun.light(at: hour.date, over: side.city)).ink
        return ZStack(alignment: seam) {
            Rectangle()
                .frame(width: 1.5, height: length)
                .opacity(major ? 1 : 0.55)
            if numbered && major {
                Text("\(twelveHour ? (hour.hour + 11) % 12 + 1 : hour.hour)")
                    .font(.system(size: metrics.tape > 30 ? 14 : 10.5, weight: .semibold).width(.condensed))
                    .monospacedDigit()
                    .fixedSize()
                    .padding(isTop ? .bottom : .top, length + (metrics.tape > 30 ? 4 : 0.5))
            }
        }
        .foregroundStyle(ink)
        .frame(width: 40, height: metrics.tape, alignment: seam)
    }
}
