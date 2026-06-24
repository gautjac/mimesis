import Foundation

// MARK: - The match

/// A single art-historical work whose composition, palette, and mood your photo accidentally
/// echoes. Returned by Claude via a forced tool call, so the shape is always valid. Every
/// field describes a REAL, attributable work — the system prompt forbids invention.
struct ArtMatch: Codable, Equatable {
    /// The work's title, as catalogued: "Nature morte avec pot de gingembre".
    var title: String
    /// The artist's name: "Jean-Baptiste-Siméon Chardin".
    var artist: String
    /// The year (or short span) the work was made: "1739", "vers 1601", "1929–1930".
    var year: String
    /// The movement or school: "Réalisme", "Baroque", "Impressionnisme".
    var movement: String
    /// One vivid sentence on the compositional / palette / mood echo between photo and work.
    var why: String

    enum CodingKeys: String, CodingKey { case title, artist, year, movement, why }

    /// A tidy "Artist, Year" line for labels and Wikipedia queries.
    var attribution: String {
        let y = year.trimmingCharacters(in: .whitespaces)
        return y.isEmpty ? artist : "\(artist), \(y)"
    }
}

// MARK: - Errors

enum VisionError: LocalizedError {
    case missingKey
    case badImage
    case http(status: Int, message: String)
    case noToolUse
    case decoding(String)
    case transport(String)

    var errorDescription: String? {
        switch self {
        case .missingKey:
            return "Aucune clé API. Ajoute-la dans les Réglages pour réveiller le regard du conservateur."
        case .badImage:
            return "Cette image n'a pas pu être préparée — réessaie avec une autre."
        case .http(let status, let message):
            return "Erreur \(status) : \(message)"
        case .noToolUse:
            return "Le conservateur n'a rien renvoyé de lisible. Réessaie."
        case .decoding(let detail):
            return "Lecture impossible : \(detail)"
        case .transport(let detail):
            return "Réseau : \(detail)"
        }
    }
}

// MARK: - Client

/// Calls Anthropic's Messages API directly over HTTPS (Swift has no official SDK), sending a
/// base64 JPEG of whatever the user pointed at. A forced `tool_use` makes `claude-opus-4-8`
/// return STRICT structured JSON — a single real artwork (title, artist, year, movement) and
/// one vivid sentence on the echo — instead of prose. The system prompt is strict: the work
/// must be a REAL, attributable piece of art history, and the model must NEVER supply an
/// image URL (Mimésis resolves the picture itself, from Wikipedia).
///
/// `Sendable` + `async` so the UI can await a reading without blocking the camera.
struct MimesisVision: Sendable {
    private let model = "claude-opus-4-8"
    private let endpoint = URL(string: "https://api.anthropic.com/v1/messages")!
    private let anthropicVersion = "2023-06-01"

    /// Look at a JPEG and return the single closest art-historical work.
    /// - Parameter jpeg: a JPEG-encoded image (the app downsizes before calling).
    func match(jpeg: Data, lang: AppLang) async throws -> ArtMatch {
        guard !jpeg.isEmpty else { throw VisionError.badImage }
        guard let key = Keychain.apiKey(), !key.isEmpty else { throw VisionError.missingKey }

        let base64 = jpeg.base64EncodedString()

        let schema: [String: Any] = [
            "type": "object",
            "additionalProperties": false,
            "properties": [
                "title": [
                    "type": "string",
                    "description": "The exact catalogued title of ONE real, attributable artwork (painting, photograph, print, fresco) whose composition, palette, and mood the photo most echoes. Use the work's commonly catalogued title.",
                ],
                "artist": [
                    "type": "string",
                    "description": "The artist's full name, as commonly attributed. Must be a real artist who made this real work.",
                ],
                "year": [
                    "type": "string",
                    "description": "The year or short span the work was made, e.g. '1739', 'vers 1601', '1929–1930'. Approximate spans are fine for known works.",
                ],
                "movement": [
                    "type": "string",
                    "description": "The art movement, school, or period of the work, e.g. 'Réalisme', 'Baroque', 'Impressionnisme', 'École de New York'.",
                ],
                "why": [
                    "type": "string",
                    "description": "ONE vivid sentence on the precise echo — what in the composition, palette, light, or mood of the photo rhymes with this work. Concrete and specific, never generic flattery.",
                ],
            ],
            "required": ["title", "artist", "year", "movement", "why"],
        ]

        let body: [String: Any] = [
            "model": model,
            "max_tokens": 1024,
            "system": systemPrompt(lang),
            "tools": [[
                "name": "name_the_echo",
                "description": "Name the single real art-historical work the photo most echoes, with its attribution and the reason for the echo.",
                "input_schema": schema,
            ]],
            // Force the answer THROUGH the tool — guarantees validated structured output.
            "tool_choice": ["type": "tool", "name": "name_the_echo"],
            "messages": [[
                "role": "user",
                "content": [
                    [
                        "type": "image",
                        "source": [
                            "type": "base64",
                            "media_type": "image/jpeg",
                            "data": base64,
                        ],
                    ],
                    [
                        "type": "text",
                        "text": "Regarde cette photo ordinaire comme un conservateur. Quelle ŒUVRE D'ART RÉELLE de l'histoire de l'art sa composition, ses couleurs et son atmosphère rappellent-elles le plus ? Nomme-la précisément.",
                    ],
                ],
            ]],
        ]

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(key, forHTTPHeaderField: "x-api-key")
        request.setValue(anthropicVersion, forHTTPHeaderField: "anthropic-version")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.timeoutInterval = 90

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw VisionError.transport(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw VisionError.transport("réponse non-HTTP")
        }
        guard (200..<300).contains(http.statusCode) else {
            throw VisionError.http(status: http.statusCode, message: Self.errorMessage(from: data))
        }

        // Find the forced tool_use block and decode its `input`.
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = root["content"] as? [[String: Any]] else {
            throw VisionError.noToolUse
        }
        guard let toolUse = content.first(where: { ($0["type"] as? String) == "tool_use" }),
              let input = toolUse["input"] as? [String: Any] else {
            throw VisionError.noToolUse
        }
        do {
            let inputData = try JSONSerialization.data(withJSONObject: input)
            return try JSONDecoder().decode(ArtMatch.self, from: inputData)
        } catch {
            throw VisionError.decoding(error.localizedDescription)
        }
    }

    // MARK: System prompt

    private func systemPrompt(_ lang: AppLang) -> String {
        let language = lang == .fr
            ? "Réponds en français québécois, sobre et cultivé — le ton d'un cartel de musée."
            : "Respond in English, sober and cultured — the tone of a museum wall label."
        return """
        You are the curator behind Mimésis. A person points a camera at something ordinary — \
        a cluttered kitchen counter, a bus stop, light falling through a window, a friend at a \
        café — and your gift is to name the ONE real artwork in art history whose composition, \
        palette, and mood that snapshot accidentally echoes. The messy counter becomes a \
        Chardin still life; the bus stop becomes a Hopper. \(language)

        Rules — these are absolute:
        - The work MUST be REAL and attributable: a genuine painting, photograph, print, or \
        fresco that actually exists, by a real named artist, with a real title, year, and \
        movement. NEVER invent a title, artist, or work. If unsure of an exact date, give the \
        commonly accepted approximate year — but never fabricate the work itself.
        - Prefer well-known, catalogued works that are likely to have a Wikipedia article and \
        an image — Mimésis will look the picture up by your title and artist. Famous beats \
        obscure when the echo is comparable.
        - Choose for genuine visual rhyme: similar composition (framing, geometry, where the \
        eye lands), palette (the actual colours and their temperature), light, and mood. Don't \
        force a masterpiece that doesn't fit; pick the work that truly rhymes.
        - The `why` is ONE sentence, concrete and specific about the echo — name the shared \
        diagonal, the shared amber light, the shared lonely figure. Flattering but honest, \
        never vague.
        - NEVER output any URL or link. Only the title, artist, year, movement, and the why.
        - Return ONLY the structured tool call. No prose.
        """
    }

    private static func errorMessage(from data: Data) -> String {
        if let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let error = root["error"] as? [String: Any],
           let message = error["message"] as? String {
            return message
        }
        return String(data: data, encoding: .utf8) ?? "erreur inconnue"
    }
}
