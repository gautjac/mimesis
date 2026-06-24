import UIKit

/// Image helpers: normalize orientation, downscale for the API, and JPEG-encode. Kept
/// dependency-free (UIKit/CoreGraphics only).
enum ImageWork {
    /// Redraw an image upright (strip EXIF orientation) so what the model sees matches what
    /// we display, and so saved photos are stored the right way up.
    static func upright(_ image: UIImage) -> UIImage {
        guard image.imageOrientation != .up else { return image }
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }

    /// Downscale so the longest edge is at most `maxEdge`, preserving aspect. Returns the
    /// resized image (or the original if already small enough).
    static func downscaled(_ image: UIImage, maxEdge: CGFloat = 1280) -> UIImage {
        let longest = max(image.size.width, image.size.height)
        guard longest > maxEdge else { return image }
        let scale = maxEdge / longest
        let newSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    /// Encode JPEG at a quality good enough for vision but light on the wire.
    static func jpeg(_ image: UIImage, quality: CGFloat = 0.82) -> Data? {
        image.jpegData(compressionQuality: quality)
    }
}
