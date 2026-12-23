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

    let pad = NSRect(x: 0, y: 0, width: size, height: size).insetBy(dx: size * 0.1, dy: size * 0.1)
    NSColor(srgbRed: 0.106, green: 0.114, blue: 0.173, alpha: 1).setFill()
    NSBezierPath(roundedRect: pad, xRadius: size * 0.18, yRadius: size * 0.18).fill()

    // One bar along each edge of the pad: the four sliders.
    let inner = pad.insetBy(dx: size * 0.11, dy: size * 0.11)
    let gap = size * 0.12
    let bars = NSBezierPath()
    for x in [inner.minX, inner.maxX] {
        bars.move(to: NSPoint(x: x, y: inner.minY + gap))
        bars.line(to: NSPoint(x: x, y: inner.maxY - gap))
    }
    for y in [inner.minY, inner.maxY] {
        bars.move(to: NSPoint(x: inner.minX + gap, y: y))
        bars.line(to: NSPoint(x: inner.maxX - gap, y: y))
    }
    bars.lineWidth = size * 0.06
    bars.lineCapStyle = .round
    NSColor(srgbRed: 0.561, green: 0.651, blue: 1, alpha: 1).setStroke()
    bars.stroke()

    guard let data = bitmap.representation(using: .png, properties: [:]) else { throw CocoaError(.fileWriteUnknown) }
    return data
}

for points in [16, 32, 128, 256, 512] {
    try draw(points).write(to: folder.appendingPathComponent("icon_\(points)x\(points).png"))
    try draw(points * 2).write(to: folder.appendingPathComponent("icon_\(points)x\(points)@2x.png"))
}
