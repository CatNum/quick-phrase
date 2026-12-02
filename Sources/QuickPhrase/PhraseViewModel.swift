import Foundation
import SwiftUI

@MainActor
final class PhraseViewModel: ObservableObject {
    @Published private(set) var phrases: [Phrase]
    @Published private(set) var variables: [String: String]

    private let fileURL: URL
    private let variablesFileURL: URL
    private let library: PhraseLibrary

    init(fileURL: URL = PhraseViewModel.defaultFileURL) {
        self.fileURL = fileURL
        variablesFileURL = fileURL.deletingLastPathComponent().appendingPathComponent("variables.json")
        if let loadedLibrary = try? PhraseLibrary.load(from: fileURL) {
            library = loadedLibrary
        } else {
            library = PhraseLibrary()
        }
        phrases = library.phrases
        variables = (try? Self.loadVariables(from: variablesFileURL)) ?? [:]
    }

    var hasPhrases: Bool {
        !phrases.isEmpty
    }

    func search(_ query: String) -> [Phrase] {
        library.search(query)
    }

    @discardableResult
    func add(title: String, content: String, placeholdersEnabled: Bool? = nil) -> Phrase {
        let phrase = library.add(
            title: title,
            content: content,
            placeholdersEnabled: placeholdersEnabled
        )
        refreshAndSave()
        return phrase
    }

    func update(
        id: UUID,
        title: String,
        content: String,
        placeholdersEnabled: Bool
    ) {
        library.update(
            id: id,
            title: title,
            content: content,
            placeholdersEnabled: placeholdersEnabled
        )
        refreshAndSave()
    }

    func delete(id: UUID) {
        library.delete(id: id)
        refreshAndSave()
    }

    func setVariable(name: String, value: String) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            return
        }
        variables[trimmedName] = value
        saveVariables()
    }

    func removeVariable(name: String) {
        variables.removeValue(forKey: name)
        saveVariables()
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

    private func saveVariables() {
        do {
            try FileManager.default.createDirectory(
                at: variablesFileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder().encode(variables)
            try data.write(to: variablesFileURL, options: .atomic)
        } catch {
            NSLog("Unable to save variables: \(error.localizedDescription)")
        }
    }

    private static func loadVariables(from fileURL: URL) throws -> [String: String] {
        let data = try Data(contentsOf: fileURL)
        return try JSONDecoder().decode([String: String].self, from: data)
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
