// Draws the app icon at every size: swift make-icon.swift <output.iconset>
import AppKit

let folder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

func draw(_ pixels: Int) throws -> Data {
    let size = CGFloat(pixels)
    guard let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    ) else { throw CocoaError(.fileWriteUnknown) }
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)

    let cloth = NSRect(x: 0, y: 0, width: size, height: size).insetBy(dx: size * 0.1, dy: size * 0.1)
    NSColor(srgbRed: 0.106, green: 0.114, blue: 0.173, alpha: 1).setFill()
    NSBezierPath(roundedRect: cloth, xRadius: size * 0.18, yRadius: size * 0.18).fill()

    let seam = cloth.insetBy(dx: size * 0.12, dy: size * 0.12)
    let stitches = NSBezierPath(roundedRect: seam, xRadius: size * 0.09, yRadius: size * 0.09)
    stitches.lineWidth = size * 0.045
    stitches.lineCapStyle = .round
    stitches.setLineDash([size * 0.085, size * 0.085], count: 2, phase: 0)
    NSColor(srgbRed: 0.561, green: 0.651, blue: 1, alpha: 1).setStroke()
    stitches.stroke()

    guard let data = bitmap.representation(using: .png, properties: [:]) else { throw CocoaError(.fileWriteUnknown) }
    return data
}

for points in [16, 32, 128, 256, 512] {
    try draw(points).write(to: folder.appendingPathComponent("icon_\(points)x\(points).png"))
    try draw(points * 2).write(to: folder.appendingPathComponent("icon_\(points)x\(points)@2x.png"))
}
