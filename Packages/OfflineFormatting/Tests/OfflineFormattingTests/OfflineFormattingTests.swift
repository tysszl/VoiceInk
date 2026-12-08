import Testing
@testable import OfflineFormatting

struct LowercaseTests {
    @Test(arguments: [
        ("A quick test", "a quick test"),
        ("I think so", "i think so"),
        ("Hey Sarah, I'm sure. I'll be in Boston on Friday.", "hey sarah, i'm sure. i'll be in boston on friday."),
        ("Meet in Q4.", "meet in q4."),
    ])
    func lowercasesSentenceStartsNamesAndI(text: String, expected: String) {
        #expect(Lowercase.apply(text, terms: []) == expected)
    }

    @Test func keepsAcronyms() {
        #expect(Lowercase.apply("The API and CO2 data, the U.S. and two PDFs.", terms: [])
            == "the API and CO2 data, the U.S. and two PDFs.")
        #expect(Lowercase.apply("Send the PDF's link.", terms: []) == "send the PDF's link.")
    }

    @Test(arguments: ["LOL", "LMAO", "OMG", "OK", "BTW", "IDK", "TBH", "IMO", "LMK"])
    func chatAcronymsGoLowercase(word: String) {
        #expect(Lowercase.apply("\(word), see you.", terms: []) == "\(word.lowercased()), see you.")
    }

    @Test func timesGoLowercase() {
        #expect(Lowercase.apply("Meet at 5 PM or 9 A.M. tomorrow", terms: []) == "meet at 5 pm or 9 a.m. tomorrow")
    }

    @Test func dictionaryTermsKeepTheirSpelling() {
        #expect(Lowercase.apply("Ask OpenAI about GitHub, TypeScript and macOS on my iPhone.",
                                terms: ["OpenAI", "GitHub", "TypeScript", "macOS", "iPhone"])
            == "ask OpenAI about GitHub, TypeScript and macOS on my iPhone.")
    }

    @Test func aLowercaseTermLowercasesAnAcronym() {
        #expect(Lowercase.apply("Read the FAQ and the API.", terms: ["faq"]) == "read the faq and the API.")
    }
}

struct TermCasingTests {
    @Test func restoresOnlyWhereTheTermWasWritten() {
        #expect(TermCasing.apply(["Swift"], to: "a swift reply in swift, swiftly", before: "A swift reply in Swift, swiftly")
            == "a swift reply in Swift, swiftly")
    }

    @Test func leavesTextAlreadyInForm() {
        #expect(TermCasing.apply(["GitHub"], to: "On GitHub.", before: "On GitHub.") == "On GitHub.")
    }
}

struct RegexCacheTests {
    @Test func compilesEachPatternAndOptionsOnce() {
        let first = RegexCache.expression("cached", options: .caseInsensitive)
        #expect(first != nil)
        #expect(first === RegexCache.expression("cached", options: .caseInsensitive))
        #expect(first !== RegexCache.expression("cached"))
        #expect(RegexCache.expression("(") == nil)
    }
}

struct TrailingPeriodTests {
    @Test(arguments: [
        ("On my way.", "On my way"), ("so am I.", "so am I"), ("See you at 5.", "See you at 5"),
        ("It was $3.50 cheaper, thanks.", "It was $3.50 cheaper, thanks"), ("Go to example.com.", "Go to example.com"),
        ("They said \"hi\".", "They said \"hi\""),
    ])
    func oneSentenceLosesItsPeriod(text: String, expected: String) { #expect(TrailingPeriod.strip(text) == expected) }

    @Test(arguments: [
        "On my way. See you.", "Really? Yes.", "Great! Thanks.", "Well... ok.", "Wait… ok.", "Hi\nthere.", "Hi\n\nthere.",
    ])
    func severalSentencesOrLinesKeepTheirs(text: String) { #expect(TrailingPeriod.strip(text) == text) }

    @Test(arguments: ["Ready?", "Ready!", "Well...", "Well…", "No period", "", "."])
    func otherEndingsStay(text: String) { #expect(TrailingPeriod.strip(text) == text) }

    @Test(arguments: [
        "Eggs, milk, etc.", "At 5 p.m.", "Ask the Dr.", "Ask Mr.", "In the U.S.", "in the u.s.", "Call Sarah J.", "It costs 3.5.", "Update to v2.0.1.", "1.",
    ])
    func abbreviationsAndDecimalsStay(text: String) { #expect(TrailingPeriod.strip(text) == text) }
}

struct SpokenCuesTests {
    @Test(arguments: [
        ("See you soon. Exclamation mark.", "See you soon!"),
        ("That's great! Exclamation mark.", "That's great!"),
        ("Wait, exclamation point", "Wait!"),
        ("Really question mark?", "Really?"),
        ("Are you coming, question mark?", "Are you coming?"),
        ("What is that? Question mark.", "What is that?"),
        ("Is it at 5 p.m. question mark", "Is it at 5 p.m.?"),
        ("Wow. Exclamation mark. Exclamation mark.", "Wow!!"),
        ("Done.\n\nExclamation mark.", "Done!"),
        ("Question mark.", "?"),
    ])
    func marksReplaceThePunctuationAroundThem(text: String, expected: String) {
        #expect(SpokenCues.apply(text) == expected)
    }

    @Test(arguments: [
        ("First line. New paragraph. Second line.", "First line.\n\nSecond line."),
        ("Done. New paragraph. Next item", "Done.\n\nNext item"),
        ("Line one, new line, line two", "Line one\nline two"),
        ("Hello, new line, how are you", "Hello\nhow are you"),
        ("To buy: new line milk NEW LINE eggs", "To buy:\nmilk\neggs"),
        ("One new line new line two", "One\n\ntwo"),
        ("The question mark, new line, next", "The question mark\nnext"),
    ])
    func lineBreaksKeepSentencePunctuation(text: String, expected: String) {
        #expect(SpokenCues.apply(text) == expected)
    }

    @Test(arguments: [
        ("Great exclamation mark see you there", "Great! See you there"),
        ("Ready question mark, i'm here", "Ready? I'm here"),
        ("Thanks new paragraph talk soon.", "Thanks\n\nTalk soon."),
        ("Great exclamation mark new line see you", "Great!\nSee you"),
        ("Which one question mark iPhone or Mac", "Which one? iPhone or Mac"),
        ("Where question mark example.com has it", "Where? example.com has it"),
    ])
    func capitalizesTheNextSentence(text: String, expected: String) {
        #expect(SpokenCues.apply(text) == expected)
    }

    @Test(arguments: [
        "They launched a new line of shoes", "Our new line ships Friday", "the exclamation mark is missing",
        "question mark tattoo", "I want question mark tattoos", "Press question mark key", "It ends with question mark",
        "New line starts here", "New paragraph.", "Question mark looks odd here", "Two question marks", "The question mark's color",
        "No cues here. At all?", "",
    ])
    func nounsAndOtherTextStay(text: String) { #expect(SpokenCues.apply(text) == text) }
}

struct FinalizeTests {
    private func format(_ text: String, lowercase: Bool = true, dropTrailingPeriod: Bool = true) -> String {
        OfflineFormatting.finalize(
            OfflineFormatting.applySpokenCues(text), lowercase: lowercase, dropTrailingPeriod: dropTrailingPeriod,
            vocabularyTerms: ["GitHub"])
    }

    @Test(arguments: [
        ("See you soon. Exclamation mark.", "see you soon!"),
        ("On my way.", "on my way"),
        ("I pushed it to GitHub.", "i pushed it to GitHub"),
        ("Pushed it. LMK if the API works.", "pushed it. lmk if the API works."),
        ("Thanks. New paragraph. Talk soon.", "thanks.\n\ntalk soon."),
    ])
    func bothSwitches(text: String, expected: String) { #expect(format(text) == expected) }

    @Test func eachSwitchWorksAlone() {
        #expect(format("On my way.", lowercase: false) == "On my way")
        #expect(format("On my way.", dropTrailingPeriod: false) == "on my way.")
        #expect(format("On my way.", lowercase: false, dropTrailingPeriod: false) == "On my way.")
    }
}
