import AppKit

// 앱 아이콘을 그려 iconset 폴더에 저장한다. 사용법: make-icon <폴더.iconset>
let folder = CommandLine.arguments[1]
try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)

func rgb(_ hex: Int, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: alpha)
}

// 1024 x 1024 기준으로 그린다
func draw() {
    let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 186, yRadius: 186)
    NSGradient(colors: [rgb(0x8FE3FF), rgb(0x3D8BFF), rgb(0x2A4BD8)])!.draw(in: tile, angle: -70)

    // 트랙패드 모양의 유리판을 반으로 나눈다
    let pad = NSRect(x: 212, y: 292, width: 600, height: 440)
    let glass = NSBezierPath(roundedRect: pad, xRadius: 104, yRadius: 104)
    let halves = [
        (NSRect(x: pad.minX, y: pad.minY, width: 290, height: pad.height), rgb(0xFFC24A, 0.95), rgb(0xFF9F2E, 0.75)),
        (NSRect(x: pad.maxX - 290, y: pad.minY, width: 290, height: pad.height), rgb(0xFFFFFF, 0.62), rgb(0xFFFFFF, 0.28)),
    ]
    for (half, top, bottom) in halves {
        NSGraphicsContext.saveGraphicsState()
        glass.addClip()
        NSGradient(starting: top, ending: bottom)!.draw(in: half, angle: -90)
        NSGraphicsContext.restoreGraphicsState()
    }

    // 유리 가장자리의 빛
    NSGraphicsContext.saveGraphicsState()
    let gap = NSBezierPath(rect: halves[0].0)
    gap.append(NSBezierPath(rect: halves[1].0))
    gap.addClip()
    let edge = NSBezierPath(roundedRect: pad.insetBy(dx: 5, dy: 5), xRadius: 99, yRadius: 99)
    edge.lineWidth = 10
    rgb(0xFFFFFF, 0.75).setStroke()
    edge.stroke()
    NSGraphicsContext.restoreGraphicsState()

    // 밝기와 볼륨 막대
    for (x, top) in [(CGFloat(357), CGFloat(500)), (667, 612)] {
        let bar = NSBezierPath()
        bar.move(to: NSPoint(x: x, y: 412))
        bar.line(to: NSPoint(x: x, y: top))
        bar.lineWidth = 64
        bar.lineCapStyle = .round
        rgb(0xFFFFFF).setStroke()
        bar.stroke()
    }
}

for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = size * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                                      bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                      colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        let transform = NSAffineTransform()
        transform.scale(by: CGFloat(pixels) / 1024)
        transform.concat()
        draw()
        let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: folder + "/" + name))
    }
}
