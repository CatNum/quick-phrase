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

    @Test
    func placeholdersUseTheSameValueForRepeatedNames() {
        let content = "将 {{开发分支}} 提交到远程，确认 {{开发分支}} 已同步"

        #expect(PlaceholderResolver.names(in: content) == ["开发分支"])
        #expect(
            PlaceholderResolver.replacing(content, values: ["开发分支": "codex/ads-migration"])
                == "将 codex/ads-migration 提交到远程，确认 codex/ads-migration 已同步"
        )
    }

    @Test
    func phrasesWithPlaceholdersAlwaysEnablePlaceholderSupport() {
        let phrase = Phrase(
            title: "提交",
            content: "将 {{开发分支}} 提交到远程",
            placeholdersEnabled: false
        )

        #expect(phrase.hasPlaceholders)
        #expect(phrase.placeholdersEnabled)
    }
}
