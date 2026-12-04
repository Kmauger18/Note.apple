import AppIntents
import Foundation
import UserNotifications

/// Action Raccourcis « Afficher ma dernière note ».
/// Utilisable depuis Toucher au dos, le bouton Action, Siri, l'écran d'accueil…
struct ShowLastNoteIntent: AppIntent {
    static var title: LocalizedStringResource = "Afficher ma dernière note"

    static var description = IntentDescription(
        "Affiche le texte de la dernière note enregistrée, sans ouvrir l’app."
    )

    static var openAppWhenRun: Bool = false

    @Parameter(title: "Envoyer aussi une notification", default: false)
    var sendNotification: Bool

    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        guard let note = SharedNoteStore.load() else {
            return .result(value: "", dialog: "Aucune note enregistrée pour le moment.")
        }

        if sendNotification {
            await NoteNotifier.post(note)
        }

        let text = note.fullText
        return .result(value: text, dialog: "\(text)")
    }
}

/// Envoie une notification locale immédiate contenant la note.
enum NoteNotifier {
    static func post(_ note: SharedNote) async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()

        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            break
        case .notDetermined:
            let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
            guard granted else { return }
        default:
            return
        }

        let content = UNMutableNotificationContent()
        content.title = note.title
        content.body = note.body.isEmpty ? note.title : note.body
        content.sound = .default
        content.threadIdentifier = "last-note"
        if let link = note.deepLink {
            content.userInfo = ["url": link.absoluteString]
        }

        let request = UNNotificationRequest(
            identifier: "last-note-\(UUID().uuidString)",
            content: content,
            trigger: nil
        )
        try? await center.add(request)
    }
}

/// Expose l'action dans Raccourcis / Siri / Spotlight sans configuration.
struct NotesAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ShowLastNoteIntent(),
            phrases: [
                "Afficher ma dernière note dans \(.applicationName)",
                "Ma dernière note \(.applicationName)",
                "Lis ma dernière note \(.applicationName)"
            ],
            shortTitle: "Dernière note",
            systemImageName: "note.text"
        )
    }

    static var shortcutTileColor: ShortcutTileColor = .yellow
}
