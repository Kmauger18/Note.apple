import ActivityKit
import Foundation

/// Gère l'unique Live Activity « dernière note ».
@MainActor
final class LiveActivityManager {
    static let shared = LiveActivityManager()

    private init() {}

    var areActivitiesEnabled: Bool {
        ActivityAuthorizationInfo().areActivitiesEnabled
    }

    var isRunning: Bool {
        !Activity<NoteActivityAttributes>.activities.isEmpty
    }

    /// Affiche (ou met à jour) la Live Activity avec la note donnée.
    /// Retourne `false` si les Live Activities sont désactivées ou si la demande échoue.
    @discardableResult
    func present(_ note: SharedNote) -> Bool {
        guard areActivitiesEnabled else { return false }

        let content = ActivityContent(
            state: NoteActivityAttributes.ContentState(note: note),
            staleDate: nil
        )

        if let activity = Activity<NoteActivityAttributes>.activities.first {
            Task {
                await activity.update(content)
            }
            return true
        }

        do {
            _ = try Activity<NoteActivityAttributes>.request(
                attributes: NoteActivityAttributes(),
                content: content,
                pushType: nil
            )
            return true
        } catch {
            print("Live Activity : échec de la demande — \(error.localizedDescription)")
            return false
        }
    }

    /// Met à jour la Live Activity uniquement si elle est déjà affichée.
    func updateIfRunning(with note: SharedNote) {
        guard let activity = Activity<NoteActivityAttributes>.activities.first else { return }
        let content = ActivityContent(
            state: NoteActivityAttributes.ContentState(note: note),
            staleDate: nil
        )
        Task {
            await activity.update(content)
        }
    }

    func endAll() {
        let activities = Activity<NoteActivityAttributes>.activities
        Task {
            for activity in activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }
}
