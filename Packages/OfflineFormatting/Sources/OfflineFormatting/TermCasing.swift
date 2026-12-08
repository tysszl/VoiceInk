import Foundation

/// Writes Dictionary terms in their Dictionary form after lowercasing, so a
/// Mode that lowercases everything still writes GitHub, macOS and TypeScript.
/// A term is restored only where the text before lowercasing wrote it in that
/// form, so with "Swift" in the Dictionary, "a swift reply" stays an ordinary
/// word. Whole words only.
enum TermCasing {
    static func apply(_ terms: [String], to cleaned: String, before raw: String) -> String {
        terms.reduce(cleaned) { result, term in
            let term = term.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !term.isEmpty, term != term.lowercased() else { return result }
            // Which of the term's appearances the speaker said as the term:
            // matched by order when lowercasing kept them all, else only when every one was.
            let source = raw as NSString
            let said = matches(of: term, in: raw, caseInsensitive: true).map { source.substring(with: $0) == term }
            let found = matches(of: term, in: result, caseInsensitive: true)
            guard said.contains(true) else { return result }
            let restore: [NSRange]
            if said.count == found.count {
                restore = zip(found, said).filter(\.1).map(\.0)
            } else if !said.contains(false) {
                restore = found
            } else {
                return result
            }
            let output = NSMutableString(string: result)
            for range in restore.reversed() {
                output.replaceCharacters(in: range, with: term)
            }
            return output as String
        }
    }

    private static func matches(of term: String, in text: String, caseInsensitive: Bool) -> [NSRange] {
        let pattern = "(?<![\\p{L}\\p{N}_/-])" + NSRegularExpression.escapedPattern(for: term) + "(?![\\p{L}\\p{N}_-])"
        guard let regex = RegexCache.expression(pattern, options: caseInsensitive ? .caseInsensitive : []) else { return [] }
        return regex.matches(in: text, range: NSRange(location: 0, length: (text as NSString).length)).map(\.range)
    }
}
