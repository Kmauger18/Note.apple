import Foundation

/// Règles de découpage du texte façon Notes : la première ligne est le titre.
enum NoteText {
    static let untitled = "Nouvelle note"
    static let noAdditionalText = "Aucun texte supplémentaire"

    private static func split(_ content: String) -> (firstLine: String, rest: String) {
        guard let range = content.rangeOfCharacter(from: .newlines) else {
            return (content, "")
        }
        return (String(content[..<range.lowerBound]), String(content[range.upperBound...]))
    }

    static func title(of content: String) -> String {
        let first = split(content).firstLine.trimmingCharacters(in: .whitespaces)
        return first.isEmpty ? untitled : first
    }

    static func body(of content: String) -> String {
        split(content).rest.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func previewLine(of content: String) -> String {
        let line = body(of: content)
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty }
        return line ?? noAdditionalText
    }

    static func isBlank(_ content: String) -> Bool {
        content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
