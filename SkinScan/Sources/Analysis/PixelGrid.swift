import CoreGraphics
import Foundation

/// A downscaled RGBA snapshot of an image that supports cheap region statistics.
///
/// Pixels are stored row-major as `[R, G, B, A, R, G, B, A, ...]` with the
/// origin in the **top-left** corner, each channel in `0...255`.
struct PixelGrid {
    let width: Int
    let height: Int
    let pixels: [UInt8]

    /// Build a grid from a `CGImage`, downscaling so the longest edge is at most
    /// `maxDimension` pixels (keeps sampling fast on large camera photos).
    init?(image: CGImage, maxDimension: Int = 512) {
        let longest = max(image.width, image.height)
        let scale = longest > maxDimension ? Double(maxDimension) / Double(longest) : 1.0
        let width = max(1, Int((Double(image.width) * scale).rounded()))
        let height = max(1, Int((Double(image.height) * scale).rounded()))
        let bytesPerRow = width * 4

        var data = [UInt8](repeating: 0, count: width * height * 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue

        let drew: Bool = data.withUnsafeMutableBytes { buffer in
            guard
                let base = buffer.baseAddress,
                let context = CGContext(
                    data: base,
                    width: width,
                    height: height,
                    bitsPerComponent: 8,
                    bytesPerRow: bytesPerRow,
                    space: colorSpace,
                    bitmapInfo: bitmapInfo
                )
            else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }

        guard drew else { return nil }
        self.width = width
        self.height = height
        self.pixels = data
    }

    /// Average `(red, green, blue)` in `0...255` over the pixels inside `rect`.
    func averageColor(in rect: CGRect) -> (r: Double, g: Double, b: Double) {
        let (x0, y0, x1, y1) = clamped(rect)
        guard x1 > x0, y1 > y0 else { return (0, 0, 0) }

        var rSum = 0.0, gSum = 0.0, bSum = 0.0, count = 0.0
        for y in y0..<y1 {
            let rowStart = y * width * 4
            for x in x0..<x1 {
                let i = rowStart + x * 4
                rSum += Double(pixels[i])
                gSum += Double(pixels[i + 1])
                bSum += Double(pixels[i + 2])
                count += 1
            }
        }
        return (rSum / count, gSum / count, bSum / count)
    }

    /// Standard deviation of perceived luminance inside `rect` — a simple proxy
    /// for visible texture / unevenness.
    func luminanceStdDev(in rect: CGRect) -> Double {
        let (x0, y0, x1, y1) = clamped(rect)
        guard x1 > x0, y1 > y0 else { return 0 }

        var sum = 0.0, sumSq = 0.0, count = 0.0
        for y in y0..<y1 {
            let rowStart = y * width * 4
            for x in x0..<x1 {
                let i = rowStart + x * 4
                let lum = 0.299 * Double(pixels[i])
                    + 0.587 * Double(pixels[i + 1])
                    + 0.114 * Double(pixels[i + 2])
                sum += lum
                sumSq += lum * lum
                count += 1
            }
        }
        guard count > 1 else { return 0 }
        let mean = sum / count
        let variance = max(0, sumSq / count - mean * mean)
        return variance.squareRoot()
    }

    /// Clamp a rect (in pixel coordinates) to valid integer bounds.
    private func clamped(_ rect: CGRect) -> (Int, Int, Int, Int) {
        let x0 = max(0, min(width, Int(rect.minX.rounded(.down))))
        let x1 = max(0, min(width, Int(rect.maxX.rounded(.up))))
        let y0 = max(0, min(height, Int(rect.minY.rounded(.down))))
        let y1 = max(0, min(height, Int(rect.maxY.rounded(.up))))
        return (x0, y0, x1, y1)
    }
}
