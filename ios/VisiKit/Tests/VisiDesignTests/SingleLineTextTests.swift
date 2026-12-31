import Testing

@testable import VisiDesign

/// ADR-004 rule 1: what a single-line field holds, and what counts as its Done key.
@MainActor
struct SingleLineTextTests {
    @Test func eachLineBreakOrTabBecomesOneSpace() {
        #expect(VisiTextField.singleLine("a\nb\r\nc\rd\te\u{2028}f") == "a b c d e f")
        #expect(VisiTextField.singleLine("a\n\nb\n") == "a  b ")
        #expect(VisiTextField.singleLine(" Lari 5 km ") == " Lari 5 km ")
    }

    @Test func oneLineBreakInPlaceOfNothingOrASelectionIsTheDoneKey() {
        let old = "Run 5 km"
        #expect(VisiTextField.isReturn(old: old, new: "Run 5 km\n"))
        #expect(VisiTextField.isReturn(old: old, new: "Run\n 5 km"))
        #expect(VisiTextField.isReturn(old: old, new: "\n 5 km"))
        #expect(VisiTextField.isReturn(old: old, new: "Run \n"))
        #expect(VisiTextField.isReturn(old: old, new: "\n"))
        #expect(VisiTextField.isReturn(old: "", new: "\n"))
    }

    @Test func pastedTextIsNotTheDoneKey() {
        let old = "Run 5 km"
        #expect(!VisiTextField.isReturn(old: old, new: "Run 5 km\nSwim"))
        #expect(!VisiTextField.isReturn(old: old, new: "Run 5 km\n\n"))
        #expect(!VisiTextField.isReturn(old: old, new: "Run\t5 km"))
        #expect(!VisiTextField.isReturn(old: old, new: "a\nb 5 km"))
    }
}
