// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import UIKit

@MainActor
enum CinemaArt {
    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.totalCostLimit = 40 * 1024 * 1024
        return cache
    }()

    static func image(_ film: Film) -> UIImage {
        let key = film.slotID as NSString
        if let hit = cache.object(forKey: key) { return hit }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let image = UIGraphicsImageRenderer(size: .init(width: 1200, height: 900), format: format).image {
            draw(film, in: $0.cgContext)
        }
        cache.setObject(image, forKey: key, cost: 1200 * 900 * 4)
        return image
    }

    private static func draw(_ film: Film, in canvas: CGContext) {
        let colors = film.palette.map { hex in
            UIColor(
                red: CGFloat(hex >> 16) / 255, green: CGFloat((hex >> 8) & 255) / 255,
                blue: CGFloat(hex & 255) / 255, alpha: 1
            ).cgColor
        }
        let sky = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: Array(colors.prefix(3)) as CFArray, locations: nil)
        if let sky {
            canvas.drawLinearGradient(sky, start: .zero, end: CGPoint(x: 0, y: 540), options: [.drawsAfterEndLocation])
        }
        let phase = CGFloat(film.scene)
        let sun = CGPoint(x: 600 + 115 * cos(phase * 2.4), y: 350 + 35 * sin(phase))
        let radius: CGFloat = film.scene.isMultiple(of: 3) ? 127 : 78
        canvas.setFillColor(colors[3])
        canvas.fillEllipse(in: CGRect(x: sun.x - radius, y: sun.y - radius, width: radius * 2, height: radius * 2))
        for layer in 0..<3 {
            let depth = CGFloat(layer)
            canvas.setFillColor(colors[4 + layer])
            canvas.beginPath()
            canvas.move(to: CGPoint(x: 0, y: 900))
            for x in stride(from: CGFloat(0), through: 1200, by: 4) {
                let t = x / 1200
                let wave = phase * 12 + depth * 2.3
                let ridge = 63 * sin(t * 8 + wave) + 32 * sin(t * 17 - wave)
                let rock = 11 * cos(53 * t + wave) + 3 * sin(176 * t) + 2 * cos(416 * t)
                let y = 486 + 102 * depth - abs(t - 0.5) * 300 + ridge + rock
                canvas.addLine(to: CGPoint(x: x, y: y))
            }
            canvas.addLine(to: CGPoint(x: 1200, y: 900))
            canvas.fillPath()
        }
        canvas.setStrokeColor(colors[6])
        canvas.setLineWidth(4)
        canvas.setLineCap(.round)
        for i in 0..<5 {
            let x = 484 + CGFloat(i * 42) - 74 * cos(phase)
            let y = 235 + 27 * cos(phase + CGFloat(i) * 2)
            canvas.move(to: CGPoint(x: x - 14, y: y - 4))
            canvas.addQuadCurve(to: CGPoint(x: x, y: y + 4), control: CGPoint(x: x - 6, y: y - 4))
            canvas.addQuadCurve(to: CGPoint(x: x + 14, y: y - 6), control: CGPoint(x: x + 6, y: y - 5))
            canvas.strokePath()
        }
    }
}
