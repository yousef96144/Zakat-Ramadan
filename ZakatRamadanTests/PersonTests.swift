import Testing

struct NationalIDTests {
    @Test(arguments: ["01234567890123", "٠١٢٣٤٥٦٧٨٩٠١٢٣", "۰۱۲۳۴۵۶۷۸۹۰۱۲۳", "0١۲34567890123"])
    func preservesLeadingZeroAndNormalizesDigits(_ input: String) {
        #expect(NationalID.validated(input) == "01234567890123")
    }

    @Test(arguments: ["", "1234567890123", "123456789012345", "1234567890123A",
                      "1234567890123²", "1234567 8901234", "1234567-8901234"])
    func rejectsInvalidIDs(_ input: String) {
        #expect(NationalID.validated(input) == nil)
    }

    @Test func partialInputCanBeNormalizedBeforeSubmission() {
        #expect(NationalID.normalized("٠۱2") == "012")
        #expect(NationalID.validated("٠۱2") == nil)
    }

    @Test func includesLegacyFirestoreDigitVariants() {
        #expect(NationalID.lookupValues(for: "01234567890123") == [
            "01234567890123", "٠١٢٣٤٥٦٧٨٩٠١٢٣", "۰۱۲۳۴۵۶۷۸۹۰۱۲۳"
        ])
    }
}

struct IDCardTextParserTests {
    @Test func extractsSpacedDigitsFromArabicText() {
        #expect(IDCardTextParser.idNumbers(in: "رقم ٠١٢٣ ٤٥٦٧ ٨٩٠١٢٣") == ["01234567890123"])
    }

    @Test func keepsDistinctCandidatesForAmbiguityDetection() {
        let text = "01234567890123\n98765432109876"
        #expect(IDCardTextParser.idNumbers(in: text) == ["01234567890123", "98765432109876"])
    }

    @Test(arguments: ["1234567890123", "123456789012345", "1234567-8901234"])
    func ignoresIncompleteOrOversizedRuns(_ input: String) {
        #expect(IDCardTextParser.idNumbers(in: input).isEmpty)
    }

    @Test func collapsesWhitespaceInNames() {
        #expect(IDCardTextParser.name(in: "  أحمد\n  علي  ") == "أحمد علي")
    }

    @Test(arguments: ["", "   ", "---", "أحمد ١٢", "A@B"])
    func rejectsNonNameText(_ input: String) {
        #expect(IDCardTextParser.name(in: input) == nil)
    }
}
