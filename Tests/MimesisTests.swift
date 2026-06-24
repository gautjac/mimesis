import XCTest
@testable import Mimesis

/// Pure-logic tests for the parts of Mimésis that don't need a camera, a network, or a key:
/// the strict decoding of an art match, the cartel attribution line, and the Wikipedia
/// candidate-query builder that turns a match into honest search strings.
final class MimesisTests: XCTestCase {

    // MARK: ArtMatch decoding

    /// The forced tool_use returns a flat JSON object; it must decode into ArtMatch exactly.
    func testArtMatchDecodesFromToolInput() throws {
        let json = """
        {
          "title": "Nature morte avec pot de gingembre",
          "artist": "Jean-Baptiste-Siméon Chardin",
          "year": "vers 1739",
          "movement": "Réalisme",
          "why": "Le même empilement humble d'objets domestiques baignés d'une lumière brune et chaude."
        }
        """.data(using: .utf8)!

        let match = try JSONDecoder().decode(ArtMatch.self, from: json)
        XCTAssertEqual(match.title, "Nature morte avec pot de gingembre")
        XCTAssertEqual(match.artist, "Jean-Baptiste-Siméon Chardin")
        XCTAssertEqual(match.year, "vers 1739")
        XCTAssertEqual(match.movement, "Réalisme")
        XCTAssertFalse(match.why.isEmpty)
    }

    func testArtMatchDecodingFailsWhenFieldMissing() {
        let json = """
        { "title": "Sans titre", "artist": "Anonyme", "year": "1900", "movement": "Inconnu" }
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(ArtMatch.self, from: json))
    }

    // MARK: Attribution line

    func testAttributionJoinsArtistAndYear() {
        let match = ArtMatch(title: "Nighthawks", artist: "Edward Hopper",
                             year: "1942", movement: "Réalisme américain", why: "x")
        XCTAssertEqual(match.attribution, "Edward Hopper, 1942")
    }

    func testAttributionOmitsEmptyYear() {
        let match = ArtMatch(title: "Étude", artist: "Edward Hopper",
                             year: "   ", movement: "Réalisme américain", why: "x")
        XCTAssertEqual(match.attribution, "Edward Hopper")
    }

    func testPairingAttributionMatchesArtMatch() {
        let p = Pairing(photoData: Data(), title: "Nighthawks", artist: "Edward Hopper",
                        year: "1942", movement: "Réalisme américain", why: "x")
        XCTAssertEqual(p.attribution, "Edward Hopper, 1942")
    }

    // MARK: Wikipedia query building

    /// The resolver builds several candidate queries, most distinctive first, all non-empty
    /// and de-duplicated — so a famous work resolves even when titles differ across wikis.
    func testCandidateQueriesAreOrderedAndDeduped() {
        let match = ArtMatch(title: "Nighthawks", artist: "Edward Hopper",
                             year: "1942", movement: "Réalisme américain", why: "x")
        let queries = WikiResolver.candidateQueries(for: match)

        XCTAssertEqual(queries.first, "Nighthawks Edward Hopper",
                       "Most distinctive query (title + artist) comes first.")
        XCTAssertTrue(queries.contains("Nighthawks"))
        XCTAssertTrue(queries.contains("Edward Hopper Nighthawks"))
        XCTAssertEqual(Set(queries).count, queries.count, "No duplicate queries.")
        XCTAssertFalse(queries.contains(where: { $0.trimmingCharacters(in: .whitespaces).isEmpty }))
    }

    func testCandidateQueriesHandleTitleOnly() {
        let match = ArtMatch(title: "Guernica", artist: "  ",
                             year: "1937", movement: "Cubisme", why: "x")
        let queries = WikiResolver.candidateQueries(for: match)
        XCTAssertEqual(queries, ["Guernica"],
                       "With no artist, only the title query remains.")
    }

    func testCandidateQueriesEmptyWhenNothingToSearch() {
        let match = ArtMatch(title: "  ", artist: "  ", year: "", movement: "", why: "")
        XCTAssertTrue(WikiResolver.candidateQueries(for: match).isEmpty)
    }
}
