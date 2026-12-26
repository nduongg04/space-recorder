// Draws the app icon: a waveform standing on a Space bar.
// Usage: swift MakeIcon.swift <output.iconset>
import Cocoa

let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

func color(_ hex: Int, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: alpha)
}

func draw(_ pixels: Int) -> Data {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let c = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
                      space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let scale = CGFloat(pixels) / 1024
    c.scaleBy(x: scale, y: scale)

    // Apple's macOS grid: an 824pt tile centred in 1024.
    let tile = CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824),
                      cornerWidth: 186, cornerHeight: 186, transform: nil)
    c.saveGState()
    // Shadow offsets ignore the CTM.
    c.setShadow(offset: CGSize(width: 0, height: -10 * scale), blur: 24 * scale, color: color(0x000000, 0.3))
    c.addPath(tile)
    c.setFillColor(color(0xE5352B))
    c.fillPath()
    c.restoreGState()

    c.saveGState()
    c.addPath(tile)
    c.clip()
    let gradient = CGGradient(colorsSpace: space, colors: [color(0xFF5A45), color(0xD3222A)] as CFArray,
                              locations: [0, 1])!
    c.drawLinearGradient(gradient, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
    c.restoreGState()

    c.setFillColor(color(0xFFFFFF))
    let heights: [CGFloat] = [110, 220, 380, 270, 160]
    let width: CGFloat = 60, pitch: CGFloat = 104
    for (i, h) in heights.enumerated() {
        let x = 512 + (CGFloat(i) - 2) * pitch - width / 2
        c.addPath(CGPath(roundedRect: CGRect(x: x, y: 590 - h / 2, width: width, height: h),
                         cornerWidth: width / 2, cornerHeight: width / 2, transform: nil))
    }
    c.fillPath()

    // The Space bar glyph.
    c.setStrokeColor(color(0xFFFFFF))
    c.setLineWidth(52)
    c.setLineCap(.round)
    c.setLineJoin(.round)
    c.move(to: CGPoint(x: 278, y: 350))
    c.addLine(to: CGPoint(x: 278, y: 270))
    c.addLine(to: CGPoint(x: 746, y: 270))
    c.addLine(to: CGPoint(x: 746, y: 350))
    c.strokePath()

    return NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!
}

for size in [16, 32, 128, 256, 512] {
    try draw(size).write(to: output.appendingPathComponent("icon_\(size)x\(size).png"))
    try draw(size * 2).write(to: output.appendingPathComponent("icon_\(size)x\(size)@2x.png"))
}
