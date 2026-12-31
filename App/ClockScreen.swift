import SwiftUI

/// The widget's face, full screen. Drag sideways to move through the day in both cities.
struct ClockScreen: View {
    @AppStorage("top") private var topID = City.deviceID
    @AppStorage("bottom") private var bottomID = ""
    @AppStorage("palette") private var palette = Palette.runway
    @AppStorage("numerals") private var numerals = Numerals.block
    @AppStorage("twelveHour") private var twelveHour = Face.deviceUsesTwelveHour

    @State private var shift = 0
    @State private var shiftAtStart: Int?
    @State private var picking: Slot?
    @State private var showsHelp = false

    private let hoursAcross = 12.0

    private var top: City { City.find(topID) ?? .device() }
    private var bottom: City { City.find(bottomID) ?? .defaultPartner(for: top) }

    var body: some View {
        GeometryReader { geo in
            let insets = geo.safeAreaInsets
            let size = CGSize(width: geo.size.width, height: geo.size.height + insets.top + insets.bottom)
            TimelineView(.everyMinute) { context in
                let face = Face(top: top, bottom: bottom, now: context.date, shift: shift, twelveHour: twelveHour)
                ZStack {
                    FaceView(face: face, palette: palette, numerals: numerals,
                             metrics: metrics(size, insets), animated: shiftAtStart == nil,
                             onPick: { picking = $0 })
                        .contentShape(Rectangle())
                        .gesture(scrub(width: size.width))
                    if shift != 0 {
                        Button { shift = 0 } label: { ShiftPill(minutes: shift, size: 19) }
                            .buttonStyle(.plain)
                            .transition(.scale.combined(with: .opacity))
                    }
                    controls
                        .foregroundStyle(palette.tone(face.bottom.light).ink)
                        .padding(.horizontal, 20)
                        .padding(.bottom, max(insets.bottom, 16))
                        .frame(maxHeight: .infinity, alignment: .bottom)
                }
                .frame(width: size.width, height: size.height)
                // Keeps the status bar readable on the top band.
                .preferredColorScheme(face.top.light == .night ? .dark : .light)
            }
            .ignoresSafeArea()
        }
        .animation(.spring(duration: 0.4), value: shift != 0)
        .animation(.easeInOut(duration: 0.35), value: palette)
        .sensoryFeedback(.selection, trigger: shift / 60)
        .sheet(item: $picking) { slot in
            CityPicker(selected: slot == .top ? top.id : bottom.id) { city in
                if slot == .top { topID = city.id } else { bottomID = city.id }
            }
        }
        .sheet(isPresented: $showsHelp) { HelpSheet() }
    }

    private func metrics(_ size: CGSize, _ insets: EdgeInsets) -> FaceMetrics {
        FaceMetrics(tape: 58, hoursAcross: hoursAcross, numberEvery: 2,
                    numeral: min(size.width * 0.46, size.height * 0.26), label: 21, side: 22,
                    topInset: insets.top + 4, bottomInset: max(insets.bottom, 16) + 52, poster: true)
    }

    private func scrub(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { drag in
                let start = shiftAtStart ?? shift
                shiftAtStart = start
                let minutes = -drag.translation.width / width * hoursAcross * 60
                shift = max(-1440, min(1440, start + Int((minutes / 5).rounded()) * 5))
            }
            .onEnded { _ in shiftAtStart = nil }
    }

    private var controls: some View {
        HStack(spacing: 0) {
            ForEach(Palette.allCases, id: \.self) { option in
                Button { palette = option } label: { Swatch(palette: option, isOn: option == palette) }
                    .accessibilityLabel(option.title)
                    .accessibilityAddTraits(option == palette ? .isSelected : [])
            }
            Spacer(minLength: 8)
            Button {
                let all = Numerals.allCases
                withAnimation { numerals = all[(all.firstIndex(of: numerals)! + 1) % all.count] }
            } label: {
                Text("12").font(numerals.font(size: 24, poster: false)).frame(width: 44, height: 44)
            }
            .accessibilityLabel("Numerals")
            .accessibilityValue(numerals.title)
            Button { withAnimation { twelveHour.toggle() } } label: {
                Text(twelveHour ? "12h" : "24h").font(.system(size: 16, weight: .bold)).frame(width: 44, height: 44)
            }
            .accessibilityLabel(twelveHour ? "12-hour clock" : "24-hour clock")
            Button { showsHelp = true } label: {
                Image(systemName: "plus.square.on.square").font(.system(size: 18, weight: .semibold))
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Add the widget")
        }
        .buttonStyle(.plain)
    }
}

/// Day over night, the way the face wears them.
private struct Swatch: View {
    let palette: Palette
    let isOn: Bool

    var body: some View {
        VStack(spacing: 0) {
            palette.tone(.day).ground
            palette.tone(.night).ground
        }
        .frame(width: 24, height: 24)
        .clipShape(Circle())
        .padding(3)
        .overlay(Circle().strokeBorder(lineWidth: 2).opacity(isOn ? 1 : 0.25))
        .frame(width: 38, height: 44)
        .contentShape(Rectangle())
    }
}

private struct HelpSheet: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text("Put it on your Home Screen").font(.title2.bold())
            step(1, "Touch and hold an empty spot, then tap Edit and Add Widget.")
            step(2, "Search for Offset, pick a size and add it.")
            step(3, "Touch and hold the widget and tap Edit Widget to choose its two cities, their names, the colours and the numerals.")
            Text("Tap the tape on the widget to look an hour ahead or back. It returns to now after two minutes.")
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
        .padding(24)
        .padding(.top, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func step(_ number: Int, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 14) {
            Text("\(number)").font(.system(size: 24, weight: .heavy).width(.condensed)).frame(width: 16)
            Text(text)
        }
    }
}
