import Foundation

/// Resolves the matched artwork's IMAGE honestly — from a real source, never from anything
/// the model said. The vision model is forbidden to emit URLs (it would hallucinate dead or
/// wrong ones, betraying the app's honesty). Instead it gives us a real title + artist, and
/// here, on-device, we turn that into a real picture by querying Wikipedia's CORS-friendly
/// API for the best-matching article and pulling its lead image (a generous thumbnail).
///
/// We try the user's language first, then English (which has the deepest art coverage and
/// the same Commons images). If nothing resolves, we return `nil` and the UI shows a tasteful
/// text-only card — never a broken or fake image.
///
/// (Mirrors Le Régal's `resolveWiki`, ported to Swift / URLSession.)
struct WikiResolver: Sendable {

    /// What we managed to find for an artwork on Wikipedia.
    struct Hit: Sendable, Equatable {
        /// The resolved lead-image URL (Commons / upload.wikimedia.org). Nil if the article
        /// has no usable image.
        var imageURL: URL?
        var imageWidth: Int?
        var imageHeight: Int?
        /// The article's canonical page URL — useful as a "read more" link even when image-less.
        var pageURL: URL?
    }

    /// Resolve the best Wikipedia hit for a matched artwork, preferring an article that
    /// carries an image. Returns `nil` only if no article is found at all.
    func resolve(_ match: ArtMatch, lang: AppLang) async -> Hit? {
        // Build a few candidate queries, most specific first, so a famous work resolves even
        // when the exact catalogue title differs slightly across languages.
        let queries = Self.candidateQueries(for: match)
        let langs: [String] = lang == .en ? ["en"] : [lang.wikiHost, "en"]

        var firstPageOnly: Hit?
        for wl in langs {
            for q in queries {
                if let hit = await queryWiki(query: q, wikiLang: wl) {
                    if hit.imageURL != nil { return hit }
                    if firstPageOnly == nil { firstPageOnly = hit }
                }
            }
        }
        return firstPageOnly
    }

    /// Candidate search strings, most distinctive first. De-duplicated, non-empty.
    static func candidateQueries(for match: ArtMatch) -> [String] {
        let title = match.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let artist = match.artist.trimmingCharacters(in: .whitespacesAndNewlines)
        var out: [String] = []
        if !title.isEmpty && !artist.isEmpty { out.append("\(title) \(artist)") }
        if !title.isEmpty { out.append(title) }
        if !title.isEmpty && !artist.isEmpty { out.append("\(artist) \(title)") }
        // De-dup preserving order.
        var seen = Set<String>()
        return out.filter { seen.insert($0).inserted }
    }

    /// One round-trip: search for the best article and pull its lead image (1200px thumbnail,
    /// or the original if it isn't absurdly large) in a single generator query. CORS-enabled
    /// via `origin=*`; on-device URLSession doesn't need CORS but the param is harmless.
    private func queryWiki(query: String, wikiLang: String) async -> Hit? {
        var components = URLComponents(string: "https://\(wikiLang).wikipedia.org/w/api.php")!
        components.queryItems = [
            .init(name: "action", value: "query"),
            .init(name: "format", value: "json"),
            .init(name: "origin", value: "*"),
            .init(name: "generator", value: "search"),
            .init(name: "gsrsearch", value: query),
            .init(name: "gsrlimit", value: "1"),
            .init(name: "gsrnamespace", value: "0"),
            .init(name: "prop", value: "pageimages|info"),
            .init(name: "piprop", value: "thumbnail|original"),
            .init(name: "pithumbsize", value: "1200"),
            .init(name: "inprop", value: "url"),
        ]
        guard let url = components.url else { return nil }

        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue("Mimesis/1.0 (Atelier; iOS app)", forHTTPHeaderField: "User-Agent")

        let data: Data
        do {
            let (d, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                return nil
            }
            data = d
        } catch {
            Log.media.error("Wikipedia query failed: \(error.localizedDescription, privacy: .public)")
            return nil
        }

        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let queryObj = root["query"] as? [String: Any],
              let pages = queryObj["pages"] as? [String: Any],
              let page = pages.values.first as? [String: Any] else {
            return nil
        }

        var hit = Hit()
        if let fullurl = page["fullurl"] as? String { hit.pageURL = URL(string: fullurl) }

        // Prefer the original if it isn't huge; otherwise the thumbnail.
        if let thumb = page["thumbnail"] as? [String: Any],
           let src = thumb["source"] as? String, let u = URL(string: src) {
            hit.imageURL = u
            hit.imageWidth = thumb["width"] as? Int
            hit.imageHeight = thumb["height"] as? Int
        }
        if let original = page["original"] as? [String: Any],
           let src = original["source"] as? String, let u = URL(string: src) {
            let ow = original["width"] as? Int ?? 0
            if hit.imageURL == nil || ow <= 2400 {
                hit.imageURL = u
                hit.imageWidth = original["width"] as? Int
                hit.imageHeight = original["height"] as? Int
            }
        }
        return hit
    }
}
