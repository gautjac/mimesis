import Foundation
import SwiftData

/// A saved match: the user's photo paired with the art-historical work it echoes. Stores the
/// user's photo (JPEG), the matched work's attribution and the "why" line, and — when one was
/// resolved from Wikipedia — the artwork image's URL plus a cached copy of the downloaded
/// image so the gallery renders instantly and offline. If no image was ever found, the image
/// fields stay nil and the card renders as a tasteful text-only label.
@Model
final class Pairing {
    /// Stable identity.
    @Attribute(.unique) var id: UUID

    /// The user's captured/selected photo (downscaled JPEG).
    @Attribute(.externalStorage) var photoData: Data

    // The matched work.
    var title: String
    var artist: String
    var year: String
    var movement: String
    var why: String

    /// The resolved Wikipedia image URL (string form), if any. Honest provenance.
    var artworkImageURLString: String?
    /// A cached copy of the resolved artwork image, so the gallery is instant + offline.
    @Attribute(.externalStorage) var artworkImageData: Data?
    /// The Wikipedia article URL (string form), if any — a "read more" link.
    var artworkPageURLString: String?

    var savedAt: Date

    init(photoData: Data,
         title: String,
         artist: String,
         year: String,
         movement: String,
         why: String,
         artworkImageURLString: String? = nil,
         artworkImageData: Data? = nil,
         artworkPageURLString: String? = nil,
         savedAt: Date = .now) {
        self.id = UUID()
        self.photoData = photoData
        self.title = title
        self.artist = artist
        self.year = year
        self.movement = movement
        self.why = why
        self.artworkImageURLString = artworkImageURLString
        self.artworkImageData = artworkImageData
        self.artworkPageURLString = artworkPageURLString
        self.savedAt = savedAt
    }

    /// "Artist, Year" — the museum cartel line.
    var attribution: String {
        let y = year.trimmingCharacters(in: .whitespaces)
        return y.isEmpty ? artist : "\(artist), \(y)"
    }

    var artworkPageURL: URL? {
        guard let s = artworkPageURLString else { return nil }
        return URL(string: s)
    }
}
