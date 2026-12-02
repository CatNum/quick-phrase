import Foundation

public struct Phrase: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public var title: String
    public var content: String
    public var placeholdersEnabled: Bool
    public let createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        content: String,
        placeholdersEnabled: Bool? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.content = content
        self.placeholdersEnabled = placeholdersEnabled ?? PlaceholderResolver.names(in: content).isEmpty == false
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public var placeholderNames: [String] {
        PlaceholderResolver.names(in: content)
    }

    public var hasPlaceholders: Bool {
        !placeholderNames.isEmpty
    }

    public var canBeSelected: Bool {
        !hasPlaceholders || placeholdersEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case content
        case placeholdersEnabled
        case createdAt
        case updatedAt
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let content = try container.decode(String.self, forKey: .content)
        let hasPlaceholders = !PlaceholderResolver.names(in: content).isEmpty
        let storedPlaceholdersEnabled = try container.decodeIfPresent(
            Bool.self,
            forKey: .placeholdersEnabled
        ) ?? false
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        self.content = content
        placeholdersEnabled = hasPlaceholders || storedPlaceholdersEnabled
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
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
    public func add(title: String, content: String, placeholdersEnabled: Bool? = nil) -> Phrase {
        let phrase = Phrase(
            title: title,
            content: content,
            placeholdersEnabled: placeholdersEnabled
        )
        phrases.append(phrase)
        return phrase
    }

    public func update(
        id: UUID,
        title: String,
        content: String,
        placeholdersEnabled: Bool = false
    ) {
        guard let index = phrases.firstIndex(where: { $0.id == id }) else {
            return
        }

        phrases[index].title = title
        phrases[index].content = content
        phrases[index].placeholdersEnabled = placeholdersEnabled || !PlaceholderResolver.names(in: content).isEmpty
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

public enum PlaceholderResolver {
    public static func names(in content: String) -> [String] {
        var result: [String] = []
        for match in matches(in: content) {
            let name = match.name
            if !name.isEmpty, !result.contains(name) {
                result.append(name)
            }
        }
        return result
    }

    public static func replacing(
        _ content: String,
        values: [String: String]
    ) -> String {
        var result = ""
        var cursor = content.startIndex

        for match in matches(in: content) {
            result += content[cursor..<match.range.lowerBound]
            result += values[match.name] ?? String(content[match.range])
            cursor = match.range.upperBound
        }

        result += content[cursor...]
        return result
    }

    private static func matches(
        in content: String
    ) -> [(range: Range<String.Index>, name: String)] {
        var result: [(range: Range<String.Index>, name: String)] = []
        var searchStart = content.startIndex

        while searchStart < content.endIndex,
              let opening = content.range(of: "{{", range: searchStart..<content.endIndex),
              let closing = content.range(
                  of: "}}",
                  range: opening.upperBound..<content.endIndex
              ) {
            let name = content[opening.upperBound..<closing.lowerBound]
                .trimmingCharacters(in: .whitespacesAndNewlines)
            result.append((
                range: opening.lowerBound..<closing.upperBound,
                name: name
            ))
            searchStart = closing.upperBound
        }

        return result
    }
}
