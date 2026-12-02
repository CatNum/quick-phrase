import Foundation
import SwiftUI

@MainActor
final class PhraseViewModel: ObservableObject {
    @Published private(set) var phrases: [Phrase]

    private let fileURL: URL
    private let library: PhraseLibrary

    init(fileURL: URL = PhraseViewModel.defaultFileURL) {
        self.fileURL = fileURL
        if let loadedLibrary = try? PhraseLibrary.load(from: fileURL) {
            library = loadedLibrary
        } else {
            library = PhraseLibrary()
        }
        phrases = library.phrases
    }

    var hasPhrases: Bool {
        !phrases.isEmpty
    }

    func search(_ query: String) -> [Phrase] {
        library.search(query)
    }

    @discardableResult
    func add(title: String, content: String) -> Phrase {
        let phrase = library.add(title: title, content: content)
        refreshAndSave()
        return phrase
    }

    func update(id: UUID, title: String, content: String) {
        library.update(id: id, title: title, content: content)
        refreshAndSave()
    }

    func delete(id: UUID) {
        library.delete(id: id)
        refreshAndSave()
    }

    private func refreshAndSave() {
        phrases = library.phrases
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try library.save(to: fileURL)
        } catch {
            NSLog("Unable to save phrases: \(error.localizedDescription)")
        }
    }

    private static var defaultFileURL: URL {
        FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        )[0]
        .appendingPathComponent("QuickPhrase", isDirectory: true)
        .appendingPathComponent("phrases.json")
    }
}
