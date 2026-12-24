import SwiftUI

struct SignalGauge: Shape {
    let level: CGFloat

    func path(in rect: CGRect) -> Path {
        let size = min(rect.width, rect.height)
        let bounds = CGRect(x: rect.midX - size / 2, y: rect.midY - size / 2,
                            width: size, height: size)
        let circle = Path(ellipseIn: bounds)
        if level >= 1 { return circle }

        let stroke = size / 10
        let inset = bounds.insetBy(dx: stroke / 2, dy: stroke / 2)
        var path = Path(ellipseIn: inset).strokedPath(.init(lineWidth: stroke))
        if level > 0 {
            let fill = CGRect(x: bounds.minX, y: bounds.maxY - size * level,
                              width: size, height: size * level)
            path = path.union(circle.intersection(Path(fill)))
        }
        return path
    }
}

extension SignalQuality {
    // Template images let macOS choose the tint and rasterize at the display scale.
    @MainActor private static let images = Dictionary(uniqueKeysWithValues: allCases.map { quality in
        let gauge = SignalGauge(level: quality.fillLevel)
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
