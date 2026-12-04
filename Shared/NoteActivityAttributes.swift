import ActivityKit
import Foundation

/// Attributs de la Live Activity affichant la dernière note.
struct NoteActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var noteID: String
        var title: String
        var body: String
        var modifiedAt: Date

        /// La taille d'un ContentState est limitée (4 Ko) : on tronque le corps.
        static let maxBodyLength = 600

        init(noteID: String, title: String, body: String, modifiedAt: Date) {
            self.noteID = noteID
            self.title = String(title.prefix(120))
            if body.count > Self.maxBodyLength {
                self.body = String(body.prefix(Self.maxBodyLength)) + "…"
            } else {
                self.body = body
            }
            self.modifiedAt = modifiedAt
        }

        init(note: SharedNote) {
            self.init(noteID: note.id, title: note.title, body: note.body, modifiedAt: note.modifiedAt)
        }

        var deepLink: URL? {
            URL(string: "notesclone://note/\(noteID)")
        }
    }

    var createdAt: Date = Date()
}
