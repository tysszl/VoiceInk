import Foundation

/// A Mode's Drop trailing period switch, with no AI: "On my way." becomes
/// "On my way". Only for one sentence; text with another sentence or a line
/// break keeps all its punctuation. A period that belongs to the last word
/// ("etc.", "5 p.m.", "J.") stays, as do "?", "!" and an ellipsis.
enum TrailingPeriod {
    private static let abbreviations: Set<String> = [
        "dr", "mr", "mrs", "ms", "jr", "sr", "prof", "st", "vs", "etc", "inc", "ltd",
    ]

    static func strip(_ text: String) -> String {
        guard text.hasSuffix(".") else { return text }
        let body = text.dropLast()
        guard let last = body.last, !last.isWhitespace, !".…?!".contains(last),
              !body.contains(where: \.isNewline),
              body.range(of: #"[.?!…]["”’')\]]*\s"#, options: .regularExpression) == nil,
              let word = body.split(whereSeparator: \.isWhitespace).last,
              !keepsPeriod(word.trimmingCharacters(in: CharacterSet(charactersIn: "\"“”‘’'()[],")).lowercased(),
                           isWholeText: word.count == body.count)
        else { return text }
        return String(body)
    }

    private static func keepsPeriod(_ word: String, isWholeText: Bool) -> Bool {
        if abbreviations.contains(word) { return true }
        // An initial ("J."), but "so am I." ends a sentence.
        if word.count == 1, word != "i", word.first?.isLetter == true { return true }
        // "1." alone is a list number.
        if isWholeText, word.allSatisfy(\.isNumber) { return true }
        // "U.S.", "e.g.", "p.m.", "Ph.D."; and "3.5" or "v2.0.1".
        return word.range(of: #"^(\p{L}{1,2}\.)+\p{L}$|\d\.\d"#, options: .regularExpression) != nil
    }
}
