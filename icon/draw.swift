// Draws the logo. To change it, edit this and run: swift icon/draw.swift && iconutil -c icns build/AppIcon.iconset -o icon/AppIcon.icns
import SwiftUI

struct Logo: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 185, style: .continuous)
                .fill(LinearGradient(colors: [color(0x4A5470), color(0x1E2330)], startPoint: .top, endPoint: .bottom))
                .frame(width: 824, height: 824)
            // The keycap's sides, then its top face sitting a little higher.
            RoundedRectangle(cornerRadius: 110, style: .continuous)
                .fill(LinearGradient(colors: [color(0xC9CDD8), color(0x9AA0B0)], startPoint: .top, endPoint: .bottom))
                .frame(width: 580, height: 580)
                .shadow(color: .black.opacity(0.45), radius: 28, y: 22)
            RoundedRectangle(cornerRadius: 84, style: .continuous)
                .fill(LinearGradient(colors: [.white, color(0xE9EBF1)], startPoint: .top, endPoint: .bottom))
                .frame(width: 490, height: 490)
                .offset(y: -22)
            padlock.offset(y: -22)
        }
        .frame(width: 1024, height: 1024)
    }

    private var padlock: some View {
        let red = LinearGradient(colors: [color(0xEE5A3C), color(0xCC3824)], startPoint: .top, endPoint: .bottom)
        return VStack(spacing: -70) {
            RoundedRectangle(cornerRadius: 73).strokeBorder(color(0xEE5A3C), lineWidth: 40).frame(width: 166, height: 200)
            RoundedRectangle(cornerRadius: 38, style: .continuous).fill(red).frame(width: 250, height: 196)
        }
    }

    private func color(_ hex: Int) -> Color {
        Color(red: Double(hex >> 16) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

@MainActor func draw() throws {
    let folder = URL(fileURLWithPath: "build/AppIcon.iconset")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    for size in [16, 32, 128, 256, 512] {
        for scale in [1, 2] {
            let renderer = ImageRenderer(content: Logo())
            renderer.scale = CGFloat(size * scale) / 1024
            let png = NSBitmapImageRep(cgImage: renderer.cgImage!).representation(using: .png, properties: [:])!
            try png.write(to: folder.appending(path: "icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"))
        }
    }
}
try MainActor.assumeIsolated { try draw() }
