/// Instant text formatting with no AI, used by the recording pipeline.
public enum OfflineFormatting {
    /// Turns spoken punctuation into punctuation. Only for text AI did not clean up.
    public static func applySpokenCues(_ text: String) -> String {
        SpokenCues.apply(text)
    }

    /// A Mode's Lowercase and Drop trailing period switches, with or without AI.
    public static func finalize(
        _ text: String, lowercase: Bool, dropTrailingPeriod: Bool, vocabularyTerms: [String]
    ) -> String {
        var result = text
        if lowercase { result = Lowercase.apply(result, terms: vocabularyTerms) }
        if dropTrailingPeriod { result = TrailingPeriod.strip(result) }
        return result
    }
}
