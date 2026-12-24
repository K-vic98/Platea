// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import UIKit

/// Draw the product images locally. Package colors are independent of the interface.
@MainActor
enum PackArt {
    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.totalCostLimit = 32 * 1024 * 1024
        return cache
    }()

    static func image(_ coffee: Coffee, size: CGSize, traits: UITraitCollection, displayScale: CGFloat? = nil)
        -> UIImage
    {
        let scale = displayScale ?? traits.displayScale
        let key =
            "\(coffee.id)-\(size.width)-\(size.height)-\(traits.userInterfaceStyle.rawValue)-\(scale)"
            as NSString
        if let hit = cache.object(forKey: key) { return hit }
        let format = UIGraphicsImageRendererFormat(for: traits)
        if scale > 0 { format.scale = scale }
        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            let ctx = context.cgContext
            let frame = CGRect(origin: .zero, size: size)
            UIBezierPath(roundedRect: frame, cornerRadius: min(12, size.width * 0.1)).addClip()
            #if os(tvOS)
                let isDark = traits.userInterfaceStyle == .dark
                UIColor(white: isDark ? 0.19 : 0.92, alpha: 1).setFill()
            #else
                UIColor.secondarySystemBackground.resolvedColor(with: traits).setFill()
            #endif
            ctx.fill(frame)
            ctx.translateBy(x: frame.midX, y: frame.midY)
            let artScale = min(size.width / 152, size.height / 184)
            ctx.scaleBy(x: artScale, y: artScale)
            draw(coffee, in: ctx)
        }
        cache.setObject(image, forKey: key, cost: Int(size.width * size.height * image.scale * image.scale * 4))
        return image
    }

    private static func draw(_ coffee: Coffee, in ctx: CGContext) {
        let papers = [0xFAF8F3, 0x303335, 0xC69C73, 0x355452]
        let labels = [0xF5C2A0, 0xB9CCEB, 0xF8F3E9, 0xEDD893, 0xDBCBEB, 0xBBD8BE, 0xEFADAC]
        func rgb(_ hex: Int) -> UIColor {
            UIColor(
                red: CGFloat(hex >> 16) / 255, green: CGFloat(hex >> 8 & 255) / 255,
                blue: CGFloat(hex & 255) / 255, alpha: 1)
        }
        let ink = rgb(0x1C1C1E)
        let paper = rgb(papers[coffee.id % papers.count])
        let tint = rgb(labels[coffee.id % labels.count])
        let body = UIBezierPath()
        body.move(to: CGPoint(x: -46, y: -72))
        body.addLine(to: CGPoint(x: 46, y: -72))
        body.addCurve(
            to: CGPoint(x: 49, y: 70), controlPoint1: CGPoint(x: 44, y: -22), controlPoint2: CGPoint(x: 51, y: 35))
        body.addQuadCurve(to: CGPoint(x: -49, y: 70), controlPoint: CGPoint(x: 0, y: 76))
        body.addCurve(
            to: CGPoint(x: -46, y: -72), controlPoint1: CGPoint(x: -51, y: 35), controlPoint2: CGPoint(x: -44, y: -22))
        body.close()
        ctx.saveGState()
        ctx.setShadow(
            offset: .init(width: 1, height: 5), blur: 7, color: UIColor.black.withAlphaComponent(0.24).cgColor)
        paper.setFill()
        body.fill()
        ctx.restoreGState()
        body.addClip()
        for y in [-71, -69, -67, -65, -63, -61, -53, -51, -49, 67, 69] {
            ctx.setFillColor(UIColor.black.withAlphaComponent(0.14).cgColor)
            ctx.fill(CGRect(x: -50, y: CGFloat(y), width: 100, height: 0.7))
            ctx.setFillColor(UIColor.white.withAlphaComponent(0.13).cgColor)
            ctx.fill(CGRect(x: -50, y: CGFloat(y) + 0.7, width: 100, height: 0.7))
        }
        let front = coffee.id.isMultiple(of: 2) ? ink : UIColor.white
        func text(_ string: String, _ y: CGFloat, _ size: CGFloat, _ weight: UIFont.Weight, _ color: UIColor) {
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: size, weight: weight),
                .foregroundColor: color,
            ]
            let width = (string as NSString).size(withAttributes: attributes).width
            (string as NSString).draw(at: CGPoint(x: -width / 2, y: y), withAttributes: attributes)
        }
        text(coffee.roaster, -36, 16, .bold, front)
        ctx.setFillColor(tint.cgColor)
        ctx.fill(CGRect(x: -36, y: -4, width: 72, height: 45))
        text(coffee.name, 5, 6, .bold, ink)
        text(coffee.brew.rawValue, 18, 5.5, .medium, ink)
        text("250 g", 50, 5.5, .medium, front)
        let shades = [
            UIColor.black.withAlphaComponent(0.24), .white.withAlphaComponent(0.12),
            .clear, .white.withAlphaComponent(0.09), .black.withAlphaComponent(0.25),
        ]
        if let gradient = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: shades.map(\.cgColor) as CFArray,
            locations: [0, 0.12, 0.33, 0.8, 1])
        {
            ctx.drawLinearGradient(gradient, start: CGPoint(x: -49, y: 0), end: CGPoint(x: 49, y: 0), options: [])
        }
    }
}
