// Draws the widget's face to PNG on a Mac, with the same views the widget uses:
//   swiftc -parse-as-library $(find Shared -name '*.swift') Tools/Snapshot.swift -o /tmp/snapshot && /tmp/snapshot out
import AppKit
import SwiftUI

@main
struct Snapshot {
    @MainActor static func main() throws {
        let folder = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "snapshots")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try save(Sheet.sizes, to: folder.appendingPathComponent("sizes.png"))
        try save(Sheet.palettes, to: folder.appendingPathComponent("palettes.png"))
        try save(Sheet.edges, to: folder.appendingPathComponent("edges.png"))
    }

    @MainActor static func save(_ view: some View, to url: URL) throws {
        // Through a Core Graphics context, because CI machines have no Metal device.
        let scale = 2.0
        var image: CGImage?
        ImageRenderer(content: view).render(rasterizationScale: scale) { size, draw in
            guard let context = CGContext(
                data: nil, width: Int(size.width * scale), height: Int(size.height * scale),
                bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
            context.scaleBy(x: scale, y: scale)
            draw(context)
            image = context.makeImage()
        }
        guard let image,
              let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
        else { throw CocoaError(.fileWriteUnknown) }
        try png.write(to: url)
    }
}

@MainActor private enum Sheet {
    static let morning = ISO8601DateFormatter().date(from: "2026-10-14T14:48:00Z")!

    static func tile(_ size: FaceMetrics, _ top: String, _ bottom: String, palette: Palette = .runway,
                     numerals: Numerals = .block, twelve: Bool = false, shift: Int = 0, flat: Bool = false,
                     name: String? = nil) -> some View {
        let frame = size.poster ? CGSize(width: 338, height: 354)
            : CGSize(width: size.stacked ? 158 : 338, height: 158)
        let face = Face(top: City.search(top)[0], bottom: City.search(bottom)[0], topName: name,
                        now: morning, shift: shift, twelveHour: twelve)
        return FaceView(face: face, palette: palette, numerals: numerals, metrics: size, flat: flat)
            .overlay { if shift != 0 { ShiftPill(minutes: shift, size: size.poster ? 16 : 12) } }
            .frame(width: frame.width, height: frame.height)
            .background(flat ? Color(hex: 0x3A3D45) : .clear)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    static func sheet(@ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 20, content: content).padding(24).background(Color(hex: 0x868D96))
    }

    static var sizes: some View {
        sheet {
            HStack(alignment: .top, spacing: 20) {
                VStack(spacing: 38) {
                    tile(.medium, "New York", "Mumbai")
                    HStack(spacing: 22) {
                        tile(.small, "New York", "Tokyo")
                        tile(.small, "Los Angeles", "London")
                    }
                }
                tile(.large, "New York", "Tokyo")
            }
        }
    }

    static var palettes: some View {
        sheet {
            ForEach(Palette.allCases, id: \.self) { palette in
                HStack(spacing: 20) {
                    tile(.small, "New York", "Tokyo", palette: palette)
                    tile(.medium, "Los Angeles", "London", palette: palette)
                    tile(.medium, "New York", "Mumbai", palette: palette)
                }
            }
        }
    }

    static var edges: some View {
        sheet {
            ForEach(Numerals.allCases, id: \.self) { numerals in
                HStack(spacing: 20) {
                    tile(.small, "New York", "Mumbai", numerals: numerals, twelve: true)
                    tile(.medium, "San Francisco", "Ho Chi Minh", numerals: numerals, twelve: true, shift: 180)
                    tile(.small, "San Francisco", "Kathmandu", palette: .harbour, numerals: numerals)
                }
            }
            HStack(spacing: 20) {
                tile(.small, "New York", "Tokyo", flat: true)
                tile(.medium, "New York", "Boston", shift: -300, flat: true, name: "Mum and Dad’s place")
                tile(.small, "London", "Lisbon", palette: .kiosk)
            }
            HStack(alignment: .top, spacing: 20) {
                tile(.large, "Los Angeles", "Paris", palette: .court, numerals: .rounded, twelve: true, shift: 300)
                tile(.large, "Adelaide", "Reykjavik", palette: .kiosk, numerals: .serif, twelve: true)
            }
        }
    }
}
