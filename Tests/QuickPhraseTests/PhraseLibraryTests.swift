import Foundation
import Testing
@testable import QuickPhrase

struct PhraseLibraryTests {
    @Test
    func searchMatchesTitleAndContentIgnoringCase() {
        let library = PhraseLibrary(phrases: [
            Phrase(title: "Code review", content: "Please review this change"),
            Phrase(title: "Daily report", content: "Today I completed the task")
        ])

        let results = library.search("REVIEW")

        #expect(results.map(\.title) == ["Code review"])
    }

    @Test
    func saveAndLoadPreservesPhrases() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")
        defer {
            try? FileManager.default.removeItem(at: fileURL)
        }

        let original = PhraseLibrary(phrases: [
            Phrase(title: "Greeting", content: "你好，世界")
        ])

        try original.save(to: fileURL)
        let loaded = try PhraseLibrary.load(from: fileURL)

        #expect(loaded.phrases == original.phrases)
    }

    @Test
    func addUpdateAndDeleteMaintainLibraryContents() {
        let library = PhraseLibrary()
        let phrase = library.add(title: "Original", content: "First version")

        library.update(id: phrase.id, title: "Updated", content: "Second version")
        #expect(library.phrases.first?.title == "Updated")

        library.delete(id: phrase.id)
        #expect(library.phrases.isEmpty)
    }
}
