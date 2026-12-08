import Foundation

/// Spoken punctuation for text no AI cleaned up: "See you soon. Exclamation
/// mark." becomes "See you soon!". English, and only these cues: exclamation
/// mark or point, question mark, new line, new paragraph. A cue used as a noun
/// ("a new line of shoes", "question mark icon") stays as words.
enum SpokenCues {
    // The guards look through spaces only: in "What is that? Question mark."
    // the punctuation shows the cue is not part of a noun phrase.
    private static let notAfter =
        "a|an|the|my|your|his|her|our|their|its|this|that|another|every|of|with"
    private static let notBefore =
        "of|is|was|are|in|on|(?:tattoo|icon|key|symbol|button)s?"

    private static let pattern: String = {
        let start = #"(?<![\p{L}\p{N}'’-])(?<!\b(?:\#(notAfter))\s{1,3})"#
        let end = #"(?![\p{L}\p{N}'’-])(?!\s+(?:\#(notBefore))\b)[.,;:?!…]*"#
        // A mark replaces the punctuation before it, except the last period of "p.m." or "U.S.".
        let mark = #"(?:(?<!\.\p{L})\.|[,;:?!…—–\s])*"# + start
            + #"(?:(exclamation\s+(?:mark|point))|(question\s+mark))"# + end
        // A line break keeps the sentence's punctuation and drops a pause comma.
        let line = #"[,\s]*"# + start + #"(?:(new\s+line)|(new\s+paragraph))"# + end + #"\s*"#
        return mark + "|" + line
    }()
    private static let replacements = ["!", "?", "\n", "\n\n"]

    static func apply(_ text: String) -> String {
        guard let cues = RegexCache.expression(pattern, options: .caseInsensitive) else { return text }
        let source = text as NSString
        var output = ""
        var position = 0
        var capitalizeNext = false

        func append(upTo end: Int) {
            let chunk = source.substring(with: NSRange(location: position, length: end - position))
            output += capitalizeNext ? capitalizingFirstWord(of: chunk) : chunk
            if chunk.contains(where: { !$0.isWhitespace }) { capitalizeNext = false }
        }

        for match in cues.matches(in: text, range: NSRange(location: 0, length: source.length)) {
            guard let cue = replacements.indices.first(where: { match.range(at: $0 + 1).location != NSNotFound })
            else { continue }
            let isLineBreak = cue >= 2
            // With nothing before it, a cue has nothing to end. A mark said alone is still a mark.
            if match.range.location == 0, isLineBreak || match.range.length < source.length { continue }
            append(upTo: match.range.location)
            output += replacements[cue]
            position = NSMaxRange(match.range)
            // "new line" alone does not start a sentence, but one after "!" or "?" does.
            if replacements[cue] != "\n" { capitalizeNext = true }
        }
        append(upTo: source.length)
        return output
    }

    /// Only a plain lowercase word, so iPhone and example.com keep their form.
    private static func capitalizingFirstWord(of text: String) -> String {
        let word = #"^[\s"“‘(]*\p{Ll}(?=[\p{Ll}'’-]*[.,;:?!…"”’)]*(?:\s|$))"#
        guard let range = text.range(of: word, options: .regularExpression) else { return text }
        return text[range].uppercased() + text[range.upperBound...]
    }
}
