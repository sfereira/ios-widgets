import SwiftUI

/// Shows how far the face has been moved. A tap on it goes back to now.
struct ShiftPill: View {
    let minutes: Int
    let size: CGFloat

    var body: some View {
        HStack(spacing: size * 0.35) {
            Text(Face.offset(minutes: minutes))
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(minutes)))
            Image(systemName: "arrow.uturn.backward").font(.system(size: size * 0.75, weight: .heavy))
        }
        .font(.system(size: size, weight: .bold))
        .foregroundStyle(.black)
        .padding(.horizontal, size * 0.7)
        .padding(.vertical, size * 0.35)
        .background(.white, in: Capsule())
        .overlay(Capsule().strokeBorder(.black, lineWidth: 1.5))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Back to now")
    }
}
