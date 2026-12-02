import SwiftUI

/// Looks up a string that reached a view as a plain `String`.
///
/// SwiftUI localizes string *literals* in `Text`, `Button`, `Label` and friends
/// automatically, but values stored in a model or passed through a helper view
/// do not go through the localization table. Wrapping them with `L(...)` at the
/// display boundary fixes that without changing where the text comes from.
///
/// Missing entries return the original string, so paths, file names and Mole's
/// terminal output are never rewritten.
@inline(__always)
func L(_ key: String) -> LocalizedStringKey { LocalizedStringKey(key) }

/// `L` for text the app has to take apart first: the translation as a `String`, or `key` itself.
func localized(_ key: String) -> String { Bundle.main.localizedString(forKey: key, value: nil, table: nil) }

/// One of Mole's lines in the user's language: its own entry; else the entry with each number or
/// size as `%@` ("Removed 3 old saved state(s)" finds "Removed %@ old saved state(s)"); else
/// "<prefix>: %@" for a line that ends in names. Anything else stays as Mole wrote it.
func moleText(_ s: String) -> String {
    let whole = localized(s)
    if whole != s { return whole }
    let ns = s as NSString
    let numbers = moleNumber.matches(in: s, range: NSRange(location: 0, length: ns.length))
    if !numbers.isEmpty {
        var key = "", at = 0
        for m in numbers {
            key += ns.substring(with: NSRange(location: at, length: m.range.location - at)).replacingOccurrences(of: "%", with: "%%") + "%@"
            at = m.range.location + m.range.length
        }
        key += ns.substring(from: at).replacingOccurrences(of: "%", with: "%%")
        let format = localized(key)
        if format != key { return String(format: format, arguments: numbers.map { ns.substring(with: $0.range) }) }
    }
    if let colon = s.range(of: ": ") {
        let key = String(s[..<colon.lowerBound]) + ": %@"
        let format = localized(key)
        if format != key { return String(format: format, String(s[colon.upperBound...])) }
    }
    // Spinner text: "Scanning Geod temp files" is "Scanning %@" around the translated rest.
    for verb in ["Scanning", "Checking", "Cleaning", "Removing"] where s.hasPrefix(verb + " ") {
        let key = verb + " %@"
        let format = localized(key)
        if format != key { return String(format: format, moleText(String(s.dropFirst(verb.count + 1)))) }
    }
    // A name with no entry keeps its brand and translates its kind: "Arc GPU cache" finds "%@ GPU cache".
    let words = s.split(separator: " ")
    for n in stride(from: min(3, words.count - 1), through: 1, by: -1) {
        let key = "%@ " + words.suffix(n).joined(separator: " ")
        let format = localized(key)
        if format != key { return String(format: format, words.dropLast(n).joined(separator: " ")) }
    }
    return s
}

/// A whole line of Mole's ("User app cache · 8 items, 136.4MB"): each part on its own.
func moleLine(_ s: String) -> String {
    s.components(separatedBy: " · ").map { part in
        part.components(separatedBy: ", ").map(moleText).joined(separator: ", ")
    }.joined(separator: " · ")
}

private let moleNumber = try! NSRegularExpression(pattern: "[0-9]+(?:\\.[0-9]+)?(?:TB|GB|MB|KB|B)?")
