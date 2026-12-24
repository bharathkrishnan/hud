import SwiftUI

struct SignalGauge: Shape {
    let level: CGFloat
    var gap: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let size = min(rect.width, rect.height)
        let bounds = CGRect(x: rect.midX - size / 2, y: rect.midY - size / 2,
                            width: size, height: size)
        let stroke = size / 10
        let inset = bounds.insetBy(dx: stroke / 2, dy: stroke / 2)
        var path = Path(ellipseIn: inset).strokedPath(.init(lineWidth: stroke))
        if level > 0 {
            let margin = gap > 0 ? stroke + gap : 0
            let inner = bounds.insetBy(dx: margin, dy: margin)
            let circle = Path(ellipseIn: inner)
            let fill = CGRect(x: inner.minX, y: inner.maxY - inner.height * level,
                              width: inner.width, height: inner.height * level)
            path = path.union(circle.intersection(Path(fill)))
        }
        return path
    }
}

extension SignalQuality {
    // Template images let macOS choose the tint and rasterize at the display scale.
    @MainActor private static let images = Dictionary(uniqueKeysWithValues: allCases.map { quality in
        let gauge = SignalGauge(level: quality.fillLevel, gap: 1.2)
        let image = NSImage(size: NSSize(width: 16, height: 16), flipped: true) { rect in
            NSColor.black.setFill()
            NSBezierPath(cgPath: gauge.path(in: rect).cgPath).fill()
            return true
        }
        image.isTemplate = true
        return (quality, image)
    })

    @MainActor var menuImage: NSImage { Self.images[self]! }
}
