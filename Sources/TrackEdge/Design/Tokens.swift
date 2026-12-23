import AppKit
import TrackEdgeCore
import SwiftUI

/// The only place colours, sizes and timings are written down.
enum Tokens {
    enum Palette {
        static let volume = Color(hex: 0x8FA6FF)
        static let brightness = Color(hex: 0xF3C04B)
        static let keyLight = Color(hex: 0xF58FA9)
        static let media = Color(hex: 0x7FD8AE)
        static let warning = Color(hex: 0xF3A04B)
        /// Text and icons on top of a filled control colour.
        static let onControl = Color(hex: 0x191B2A)

        static let panel = Color(light: 0xF3F2F7, dark: 0x1B1D2C)
        static let pad = Color(light: 0xFFFFFF, dark: 0x25283B)
        static let tile = Color(light: 0xFFFFFF, dark: 0x25283B)
        static let track = Color(light: 0xE2E1EC, dark: 0x353952)
        static let fill = Color(light: 0xC7C9E6, dark: 0x4D5376)
        static let text = Color(light: 0x1F2133, dark: 0xF1F1F8)
        static let textMuted = Color(light: 0x5D6079, dark: 0xA9ADC7)
        static let hud = Color(hex: 0x191B2A)
        static let hudTrack = Color(hex: 0x3B3F58)
        static let hudText = Color(hex: 0xF1F1F8)
    }

    enum Space {
        static let hair: CGFloat = 2
        static let tight: CGFloat = 6
        static let small: CGFloat = 8
        static let medium: CGFloat = 12
        static let large: CGFloat = 16
    }

    enum Size {
        static let panelWidth: CGFloat = 320
        static let padHeight: CGFloat = 196
        static let strip: CGFloat = 36
        static let control: CGFloat = 34
        static let icon: CGFloat = 28
        static let mark: CGFloat = 20
        static let dot: CGFloat = 7
        static let cornerPad = CGSize(width: 288, height: 176)
        static let hud = CGSize(width: 252, height: 46)
        static let hudBar: CGFloat = 10
        static let hudValue: CGFloat = 52
        static let hudLift: CGFloat = 28
    }

    enum Radius {
        static let pad: CGFloat = 18
        static let tile: CGFloat = 12
        static let strip: CGFloat = 10
    }

    enum Stitch {
        static let width: CGFloat = 2
        static let dash: [CGFloat] = [7, 5]
        static let inset: CGFloat = 5
    }

    enum Timing {
        static let hudVisible = 1.1
        static let hudFade = 0.22
        static let level = Animation.easeOut(duration: 0.12)
        static let page = Animation.easeOut(duration: 0.18)
    }

    enum Text {
        static let title = Font.system(size: 15, weight: .semibold)
        static let body = Font.system(size: 13)
        static let strong = Font.system(size: 13, weight: .medium)
        static let caption = Font.system(size: 11)
        static let value = Font.system(size: 13, weight: .semibold).monospacedDigit()
        static let live = Font.system(size: 26, weight: .semibold).monospacedDigit()
    }
}

extension Color {
    init(hex: UInt32) { self.init(nsColor: NSColor(hex: hex)) }

    init(light: UInt32, dark: UInt32) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            NSColor(hex: appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light)
        })
    }
}

private extension NSColor {
    convenience init(hex: UInt32) {
        let channel = { (shift: UInt32) in CGFloat((hex >> shift) & 0xFF) / 255 }
        self.init(srgbRed: channel(16), green: channel(8), blue: channel(0), alpha: 1)
    }
}

extension Control {
    var tint: Color {
        switch self {
        case .volume: Tokens.Palette.volume
        case .brightness: Tokens.Palette.brightness
        case .keyLight: Tokens.Palette.keyLight
        case .media: Tokens.Palette.media
        }
    }

    var title: String {
        switch self {
        case .volume: "Volume"
        case .brightness: "Brightness"
        case .keyLight: "Keyboard light"
        case .media: "Media"
        }
    }

    var symbol: String {
        switch self {
        case .volume: "speaker.wave.2.fill"
        case .brightness: "sun.max.fill"
        case .keyLight: "keyboard"
        case .media: "forward.fill"
        }
    }
}
