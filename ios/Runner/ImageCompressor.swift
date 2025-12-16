import UIKit
import CoreImage
import ImageIO
import UniformTypeIdentifiers

class ImageCompressor {

    static func compress(
        inputPath: String,
        outputPath: String,
        maxDimension: CGFloat = 2048,
        quality: CGFloat = 0.75
    ) throws {

        let inputURL = URL(fileURLWithPath: inputPath)
        let outputURL = URL(fileURLWithPath: outputPath)

        guard let ciImage = CIImage(contentsOf: inputURL) else {
            throw NSError(domain: "ImageCompressor", code: -1, userInfo: nil)
        }

        // Calculate scale
        let width = ciImage.extent.width
        let height = ciImage.extent.height
        let scale = min(maxDimension / max(width, height), 1)

        let resized = ciImage.transformed(
            by: CGAffineTransform(scaleX: scale, y: scale)
        )

        let context = CIContext(options: [
            .useSoftwareRenderer: false
        ])

        guard let cgImage = context.createCGImage(
            resized,
            from: resized.extent
        ) else {
            throw NSError(domain: "ImageCompressor", code: -2, userInfo: nil)
        }

        guard let dest = CGImageDestinationCreateWithURL(
            outputURL as CFURL,
            UTType.jpeg.identifier as CFString,
            1,
            nil
        ) else {
            throw NSError(domain: "ImageCompressor", code: -3, userInfo: nil)
        }

        let options: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: quality,
            kCGImagePropertyJFIFIsProgressive: true
        ]

        CGImageDestinationAddImage(dest, cgImage, options as CFDictionary)
        CGImageDestinationFinalize(dest)
    }
}
