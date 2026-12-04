import AppKit
import Testing

@testable import EditorFeature

@MainActor
struct LineNumberGutterTests {
    private func gutter() -> LineNumberGutter {
        let textView = NSTextView()
        return LineNumberGutter(scrollView: NSScrollView(), textView: textView)
    }

    /// Edits `text` as the storage would, and checks the gutter that followed
    /// the edit holds what one that read the result from scratch does.
    private func expectFollows(_ text: String, replacing range: NSRange, with new: String) {
        let followed = gutter()
        let storage = NSMutableString(string: text)
        followed.reset(to: storage)

        storage.replaceCharacters(in: range, with: new)
        followed.apply(
            TextEdit(replaced: range, length: (new as NSString).length),
            to: storage
        )

        let fresh = gutter()
        fresh.reset(to: storage)
        #expect(followed.lineStarts == fresh.lineStarts, "\(range) of \(text.debugDescription) with \(new.debugDescription)")
    }

    @Test func typingANewlineStartsALine() {
        expectFollows("one\ntwo\n", replacing: NSRange(location: 2, length: 0), with: "\n")
    }

    @Test func typingWithoutANewlineOnlyMovesTheLinesAfter() {
        expectFollows("one\ntwo\nthree", replacing: NSRange(location: 1, length: 0), with: "xyz")
    }

    @Test func deletingANewlineJoinsTwoLines() {
        expectFollows("one\ntwo\nthree", replacing: NSRange(location: 3, length: 1), with: "")
    }

    @Test func replacingSeveralLinesWithOneRemovesTheirStarts() {
        expectFollows("a\nb\nc\nd\ne", replacing: NSRange(location: 1, length: 5), with: "x")
    }

    @Test func replacingEverythingStartsOver() {
        expectFollows("a\nb\nc", replacing: NSRange(location: 0, length: 5), with: "x\ny\n")
    }

    @Test func editingAtTheStartAndTheEnd() {
        expectFollows("a\nb\n", replacing: NSRange(location: 0, length: 0), with: "\n")
        expectFollows("a\nb\n", replacing: NSRange(location: 4, length: 0), with: "c")
        expectFollows("", replacing: NSRange(location: 0, length: 0), with: "a\n")
    }

    @Test func aTrailingNewlineLeavesAnEmptyLastLine() {
        let gutter = gutter()
        let text = NSMutableString(string: "a")
        gutter.reset(to: text)
        text.append("\n")
        gutter.apply(TextEdit(replaced: NSRange(location: 1, length: 0), length: 1), to: text)
        #expect(gutter.lineStarts == [0, 2])
    }
}
