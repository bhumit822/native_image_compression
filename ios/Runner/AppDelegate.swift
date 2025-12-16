import UIKit
import Flutter
import CoreImage
import ImageIO
import MobileCoreServices
import UniformTypeIdentifiers

@main
@objc class AppDelegate: FlutterAppDelegate {

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {

    let controller = window?.rootViewController as! FlutterViewController
    let channel = FlutterMethodChannel(
        name: "image_compressor",
        binaryMessenger: controller.binaryMessenger
    )

    channel.setMethodCallHandler { call, result in
        if call.method == "compressImage" {
            guard let args = call.arguments as? [String: Any],
                  let input = args["input"] as? String,
                  let output = args["output"] as? String else {
                result(FlutterError(code: "ARGS", message: "Invalid args", details: nil))
                return
            }

            let maxDim = args["maxDimension"] as? Double ?? 2048
            let quality = args["quality"] as? Double ?? 0.75

            do {
                try ImageCompressor.compress(
                    inputPath: input,
                    outputPath: output,
                    maxDimension: CGFloat(maxDim),
                    quality: CGFloat(quality)
                )
                result(output)
            } catch {
                result(FlutterError(code: "FAIL", message: error.localizedDescription, details: nil))
            }
        } else if call.method == "compressImageToHEIF" {
            guard let args = call.arguments as? [String: Any],
                  let input = args["input"] as? String,
                  let output = args["output"] as? String else {
                result(FlutterError(code: "ARGS", message: "Invalid args", details: nil))
                return
            }

            let maxDim = args["maxDimension"] as? Double ?? 2048
            let quality = args["quality"] as? Double ?? 0.85

            do {
                try ImageCompressor.compressToHEIF(
                    inputPath: input,
                    outputPath: output,
                    maxDimension: CGFloat(maxDim),
                    quality: CGFloat(quality)
                )
                result(output)
            } catch {
                result(FlutterError(code: "FAIL", message: error.localizedDescription, details: nil))
            }
        } else {
            result(FlutterMethodNotImplemented)
        }
    }

    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}



class ImageCompressor {
   static func compressToHEIF(
    inputPath: String,
    outputPath: String,
    maxDimension: CGFloat = 2048,
    quality: CGFloat = 0.85
) throws {

    let inputURL = URL(fileURLWithPath: inputPath)
    let outputURL = URL(fileURLWithPath: outputPath)

    guard let original = CIImage(contentsOf: inputURL) else {
        throw NSError(domain: "ImageCompressor", code: -1)
    }

    // Read EXIF orientation
    let exif = exifOrientation(from: inputURL)

    // 🔑 Apply orientation to pixels
    let oriented = original.oriented(forExifOrientation: exif)

    // Resize
    let width = oriented.extent.width
    let height = oriented.extent.height
    let scale = min(maxDimension / max(width, height), 1)

    let resized = oriented.transformed(
        by: CGAffineTransform(scaleX: scale, y: scale)
    )

    let context = CIContext(options: [.useSoftwareRenderer: false])

    guard let cgImage = context.createCGImage(resized, from: resized.extent) else {
        throw NSError(domain: "ImageCompressor", code: -2)
    }

    guard let dest = CGImageDestinationCreateWithURL(
        outputURL as CFURL,
        UTType.heic.identifier as CFString,
        1,
        nil
    ) else {
        throw NSError(domain: "ImageCompressor", code: -3)
    }

    // ❌ Do NOT write original orientation
    // ✅ Force orientation = 1 (pixels already rotated)
    let options: [CFString: Any] = [
        kCGImageDestinationLossyCompressionQuality: quality,
        kCGImagePropertyOrientation: 1
    ]

    CGImageDestinationAddImage(dest, cgImage, options as CFDictionary)

    guard CGImageDestinationFinalize(dest) else {
        throw NSError(domain: "ImageCompressor", code: -4)
    }
}


    static func compress(
        inputPath: String,
        outputPath: String,
        maxDimension: CGFloat = 2048,
        quality: CGFloat = 0.75
    ) throws {

        let inputURL = URL(fileURLWithPath: inputPath)
        let outputURL = URL(fileURLWithPath: outputPath)

        // Load original image
        guard let original = CIImage(contentsOf: inputURL) else {
            throw NSError(domain: "ImageCompressor", code: -1, userInfo: nil)
        }

        // Read EXIF orientation
        let exif = exifOrientation(from: inputURL)
        let ciImage = original.oriented(forExifOrientation: exif)

        // Calculate scaling
        let width = ciImage.extent.width
        let height = ciImage.extent.height
        let scale = min(maxDimension / max(width, height), 1)

        let resized = ciImage.transformed(
            by: CGAffineTransform(scaleX: scale, y: scale)
        )

        // Create context and CGImage
        let context = CIContext(options: [
            .useSoftwareRenderer: false
        ])

        guard let cgImage = context.createCGImage(
            resized,
            from: resized.extent
        ) else {
            throw NSError(domain: "ImageCompressor", code: -2, userInfo: nil)
        }

        // Create JPEG destination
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

    // MARK: - Helper to read EXIF orientation
    private static func exifOrientation(from url: URL) -> Int32 {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let orientation = properties[kCGImagePropertyOrientation] as? Int32
        else {
            return 1 // default top-left
        }
        return orientation
    }
}
