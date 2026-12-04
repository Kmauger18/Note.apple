import Foundation

/// Groupe de notes affiché dans la liste (Épinglées, Aujourd'hui, Hier…).
struct NoteSection: Identifiable {
    let id: String
    let title: String
    var notes: [Note]

    /// `notes` doit être trié par date de modification décroissante.
    static func build(from notes: [Note], now: Date = Date()) -> [NoteSection] {
        var sections: [NoteSection] = []

        let pinned = notes.filter { $0.isPinned }
        if !pinned.isEmpty {
            sections.append(NoteSection(id: "section-pinned", title: "Épinglées", notes: pinned))
        }

        for note in notes where !note.isPinned {
            let title = NoteDateFormatting.sectionTitle(for: note.modifiedAt, now: now)
            if let lastIndex = sections.indices.last, sections[lastIndex].title == title {
                sections[lastIndex].notes.append(note)
            } else {
                sections.append(NoteSection(id: "section-\(title)", title: title, notes: [note]))
            }
        }
        return sections
    }
}

enum NoteDateFormatting {
    private static let locale = Locale(identifier: "fr_FR")

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = locale
        f.dateStyle = .none
        f.timeStyle = .short
        return f
    }()

    private static let weekdayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = "EEEE"
        return f
    }()

    private static let shortDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = "dd/MM/yyyy"
        return f
    }()

    private static let monthFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = "LLLL"
        return f
    }()

    private static let longFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = "d MMMM yyyy 'à' HH:mm"
        return f
    }()

    static func sectionTitle(for date: Date, now: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Aujourd’hui" }
        if calendar.isDateInYesterday(date) { return "Hier" }

        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: date),
            to: calendar.startOfDay(for: now)
        ).day ?? 0

        if days < 7 { return "7 jours précédents" }
        if days < 30 { return "30 jours précédents" }
        if calendar.component(.year, from: date) == calendar.component(.year, from: now) {
            return monthFormatter.string(from: date).capitalized(with: locale)
        }
        return String(calendar.component(.year, from: date))
    }

    static func rowDate(_ date: Date, now: Date = Date()) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return timeFormatter.string(from: date) }
        if calendar.isDateInYesterday(date) { return "Hier" }
        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: date),
            to: calendar.startOfDay(for: now)
        ).day ?? 0
        if days < 7 { return weekdayFormatter.string(from: date).capitalized(with: locale) }
        return shortDateFormatter.string(from: date)
    }

    static func editorDate(_ date: Date) -> String {
        longFormatter.string(from: date)
    }
}
