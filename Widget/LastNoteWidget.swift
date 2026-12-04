import SwiftUI
import WidgetKit

// MARK: - Timeline

struct LastNoteEntry: TimelineEntry {
    let date: Date
    let note: SharedNote?
}

struct LastNoteProvider: TimelineProvider {
    func placeholder(in context: Context) -> LastNoteEntry {
        LastNoteEntry(date: Date(), note: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (LastNoteEntry) -> Void) {
        let note = SharedNoteStore.load() ?? (context.isPreview ? .placeholder : nil)
        completion(LastNoteEntry(date: Date(), note: note))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LastNoteEntry>) -> Void) {
        let entry = LastNoteEntry(date: Date(), note: SharedNoteStore.load())
        // L'app déclenche reloadAllTimelines() à chaque sauvegarde ; rafraîchissement de secours toutes les heures.
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date().addingTimeInterval(3600)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

// MARK: - Widget

struct LastNoteWidget: Widget {
    let kind = "LastNoteWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LastNoteProvider()) { entry in
            LastNoteWidgetView(entry: entry)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("Dernière note")
        .description("Affiche en temps réel la dernière note enregistrée.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .systemLarge,
            .accessoryRectangular,
            .accessoryInline,
            .accessoryCircular
        ])
    }
}

// MARK: - Vues

struct LastNoteWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: LastNoteEntry

    var body: some View {
        content
            .widgetURL(entry.note?.deepLink ?? URL(string: "notesclone://"))
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryInline:
            inlineView
        case .accessoryRectangular:
            rectangularView
        case .accessoryCircular:
            circularView
        default:
            systemView
        }
    }

    // Écran verrouillé — ligne au-dessus de l'heure
    private var inlineView: some View {
        Label(entry.note?.title ?? "Aucune note", systemImage: "note.text")
    }

    // Écran verrouillé — rectangle
    private var rectangularView: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 4) {
                Image(systemName: "note.text")
                Text(entry.note?.title ?? "Aucune note")
                    .font(.headline)
                    .widgetAccentable()
                    .lineLimit(1)
            }
            Text(entry.note.map { $0.body.isEmpty ? NoteText.noAdditionalText : $0.body } ?? "Écrivez une note dans l’app")
                .font(.caption)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // Écran verrouillé — cercle
    private var circularView: some View {
        ZStack {
            AccessoryWidgetBackground()
            Image(systemName: "note.text")
                .font(.title3.weight(.semibold))
                .widgetAccentable()
        }
    }

    // Écran d'accueil
    private var systemView: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: "note.text")
                Text("Notes")
                    .font(.caption.weight(.semibold))
                Spacer(minLength: 0)
            }
            .foregroundStyle(Color.notesYellow)

            if let note = entry.note {
                Text(note.title)
                    .font(family == .systemSmall ? Font.subheadline.weight(.bold) : Font.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(family == .systemSmall ? 2 : 1)

                if !note.body.isEmpty {
                    Text(note.body)
                        .font(family == .systemLarge ? Font.body : Font.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(bodyLineLimit)
                }

                Spacer(minLength: 0)

                Text(note.modifiedAt, format: .dateTime.day().month(.abbreviated).hour().minute())
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            } else {
                Text("Aucune note")
                    .font(.headline)
                Text("Écrivez une note dans l’app pour l’afficher ici.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var bodyLineLimit: Int {
        switch family {
        case .systemSmall: return 4
        case .systemMedium: return 4
        default: return 16
        }
    }
}
