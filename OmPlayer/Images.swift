import ImageIO
import UIKit

/// Decodes the bundled 1080px photos down to display size off the main thread.
enum Images {
    private static let cache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.totalCostLimit = 24 * 1024 * 1024
        return c
    }()

    static func url(_ name: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: "jpg", subdirectory: "Media/Images")
    }

    static func exists(_ name: String) -> Bool { url(name) != nil }

    static func cached(_ name: String, pixels: Int) -> UIImage? {
        cache.object(forKey: "\(name)@\(pixels)" as NSString)
    }

    static func load(_ name: String, pixels: Int) async -> UIImage? {
        if let hit = cached(name, pixels: pixels) { return hit }
        return await Task.detached(priority: .userInitiated) {
            decode(name, pixels: pixels)
        }.value
    }

    /// Synchronous variant for Now Playing artwork, which is requested off the main thread.
    static func decode(_ name: String, pixels: Int) -> UIImage? {
        let key = "\(name)@\(pixels)" as NSString
        if let hit = cache.object(forKey: key) { return hit }
        guard let url = url(name), let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: pixels,
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        let image = UIImage(cgImage: cg)
        cache.setObject(image, forKey: key, cost: cg.bytesPerRow * cg.height)
        return image
    }
}
