import Foundation

/// A Mode's Lowercase switch, with no AI: every word in lowercase, including
/// "I" and sentence starts, except acronyms (API, CO2, PDFs) and the
/// Dictionary's terms, which keep the Dictionary's spelling. A term saved in
/// lowercase ("faq") lowercases that acronym too.
enum Lowercase {
    /// Acronyms people write lowercase in a casual text anyway.
    static let chat: Set<String> = ["lol", "lmao", "omg", "ok", "okay", "am", "pm", "btw", "idk", "tbh", "imo", "lmk"]

    static func apply(_ text: String, terms: [String]) -> String {
        let lowercaseTerms = Set(terms.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { $0 == $0.lowercased() })
        guard let words = RegexCache.expression("[\\p{L}\\p{N}](?:[\\p{L}\\p{N}'’.\\-]*[\\p{L}\\p{N}])?") else { return text }
        let source = text as NSString
        let output = NSMutableString(string: text)
        for match in words.matches(in: text, range: NSRange(location: 0, length: source.length)).reversed() {
            let word = source.substring(with: match.range)
            if !keepsCapitals(word, lowercaseTerms: lowercaseTerms) {
                // Not the locale's lowercasing, which writes a Turkish dotless ı for I.
                output.replaceCharacters(in: match.range, with: word.lowercased())
            }
        }
        return TermCasing.apply(terms, to: output as String, before: text)
    }

    /// Two or more capitals and nothing else among its letters, allowing a
    /// plural or possessive "s": API, CO2, COVID-19, U.S., PDFs, PDF's.
    static func keepsCapitals(_ word: String, lowercaseTerms: Set<String>) -> Bool {
        let lowered = word.lowercased()
        if lowercaseTerms.contains(lowered) || chat.contains(lowered.replacingOccurrences(of: ".", with: "")) { return false }
        var letters = word.filter(\.isLetter)
        if letters.count > 2, letters.last == "s" { letters.removeLast() }
        return letters.count >= 2 && letters.allSatisfy(\.isUppercase)
    }
}
