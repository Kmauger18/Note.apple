import Foundation

/// Instantané d'une note, partagé entre l'app, le widget, la Live Activity et l'App Intent.
struct SharedNote: Codable, Hashable, Identifiable {
    var id: String
    var title: String
    var body: String
    var modifiedAt: Date

    /// Texte complet : titre + corps.
    var fullText: String {
        body.isEmpty ? title : title + "\n" + body
    }

    /// Lien profond ouvrant la note dans l'app.
    var deepLink: URL? {
        URL(string: "notesclone://note/\(id)")
    }

    static let placeholder = SharedNote(
        id: "placeholder",
        title: "Liste de courses",
        body: "Pain\nLait\nCafé\nPommes",
        modifiedAt: Date()
    )
}

/// Stockage partagé via l'App Group `group.com.monapp.notes`.
enum SharedNoteStore {
    /// Si tu changes l'App Group, modifie aussi App/NotesClone.entitlements et Widget/NotesWidget.entitlements.
    static let appGroupID = "group.com.monapp.notes"

    private static let lastNoteKey = "lastSavedNote"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    static func save(_ note: SharedNote) {
        guard let data = try? JSONEncoder().encode(note) else { return }
        defaults.set(data, forKey: lastNoteKey)
    }

    static func load() -> SharedNote? {
        guard let data = defaults.data(forKey: lastNoteKey) else { return nil }
        return try? JSONDecoder().decode(SharedNote.self, from: data)
    }

    static func clear() {
        defaults.removeObject(forKey: lastNoteKey)
    }
}
