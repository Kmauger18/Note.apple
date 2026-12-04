import Foundation
import SwiftData

@Model
final class Note {
    @Attribute(.unique) var uuid: UUID
    var content: String
    var createdAt: Date
    var modifiedAt: Date
    var isPinned: Bool

    init(content: String = "", isPinned: Bool = false) {
        let now = Date()
        self.uuid = UUID()
        self.content = content
        self.createdAt = now
        self.modifiedAt = now
        self.isPinned = isPinned
    }
}

extension Note {
    var title: String { NoteText.title(of: content) }
    var bodyText: String { NoteText.body(of: content) }
    var previewLine: String { NoteText.previewLine(of: content) }
    var isBlank: Bool { NoteText.isBlank(content) }

    var shared: SharedNote {
        SharedNote(id: uuid.uuidString, title: title, body: bodyText, modifiedAt: modifiedAt)
    }
}
