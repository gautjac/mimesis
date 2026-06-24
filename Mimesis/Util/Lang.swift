import Foundation

/// The app's working language for AI prose and Wikipedia lookups. FR-first: defaults to
/// French unless the device's preferred language is English. (The model is told which to
/// answer in; Wikipedia is queried in this language first, then English.)
enum AppLang: String {
    case fr
    case en

    static var current: AppLang {
        let pref = Locale.preferredLanguages.first ?? "fr"
        return pref.lowercased().hasPrefix("en") ? .en : .fr
    }

    /// The Wikipedia subdomain to try first for this language.
    var wikiHost: String { rawValue }
}
