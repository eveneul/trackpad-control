import AppKit

// A. 반반 트랙패드. 템플릿 이미지라서 메뉴바 색에 맞춰 자동으로 바뀐다
enum MenuBarIcon {
    static let image: NSImage = {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.setStroke()
            let pad = NSBezierPath(roundedRect: NSRect(x: 1.75, y: 3.25, width: 14.5, height: 11.5),
                                   xRadius: 2.75, yRadius: 2.75)
            pad.move(to: NSPoint(x: 9, y: 3.25))
            pad.line(to: NSPoint(x: 9, y: 14.75))
            pad.lineWidth = 1.5
            pad.stroke()

            let bars = NSBezierPath()
            bars.move(to: NSPoint(x: 5.4, y: 6.5)); bars.line(to: NSPoint(x: 5.4, y: 8.75))
            bars.move(to: NSPoint(x: 12.6, y: 6.5)); bars.line(to: NSPoint(x: 12.6, y: 11.5))
            bars.lineWidth = 1.75
            bars.lineCapStyle = .round
            bars.stroke()
            return true
        }
        image.isTemplate = true
        return image
    }()
}
