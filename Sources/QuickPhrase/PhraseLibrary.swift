import Foundation

public struct Phrase: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public var title: String
    public var content: String
    public let createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        content: String,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.content = content
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public final class PhraseLibrary: @unchecked Sendable {
    public private(set) var phrases: [Phrase]

    public init(phrases: [Phrase] = []) {
        self.phrases = phrases
    }

    public func search(_ query: String) -> [Phrase] {
        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)

        guard !normalizedQuery.isEmpty else {
            return phrases
        }

        return phrases.filter { phrase in
            let title = phrase.title.folding(
                options: [.caseInsensitive, .diacriticInsensitive],
                locale: .current
            )
            let content = phrase.content.folding(
                options: [.caseInsensitive, .diacriticInsensitive],
                locale: .current
            )
            return title.localizedCaseInsensitiveContains(normalizedQuery)
                || content.localizedCaseInsensitiveContains(normalizedQuery)
        }
    }

    @discardableResult
    public func add(title: String, content: String) -> Phrase {
        let phrase = Phrase(title: title, content: content)
        phrases.append(phrase)
        return phrase
    }

    public func update(id: UUID, title: String, content: String) {
        guard let index = phrases.firstIndex(where: { $0.id == id }) else {
            return
        }

        phrases[index].title = title
        phrases[index].content = content
        phrases[index].updatedAt = Date()
    }

    public func delete(id: UUID) {
        phrases.removeAll { $0.id == id }
    }

    public func save(to fileURL: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(phrases)
        try data.write(to: fileURL, options: .atomic)
    }

    public static func load(from fileURL: URL) throws -> PhraseLibrary {
        let data = try Data(contentsOf: fileURL)
        let phrases = try JSONDecoder().decode([Phrase].self, from: data)
        return PhraseLibrary(phrases: phrases)
    }
}
