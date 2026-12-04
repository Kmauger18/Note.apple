import Foundation
import SwiftData
import WidgetKit

/// Centralise la sauvegarde : SwiftData (local) + App Group (widget, Live Activity, raccourci).
@MainActor
final class NoteSyncService {
    static let shared = NoteSyncService()

    /// Contexte SwiftData principal, fourni par la liste au lancement.
    var modelContext: ModelContext?

    private var pendingCommit: Task<Void, Never>?

    private init() {}

    static var autoShowOnExit: Bool {
        UserDefaults.standard.object(forKey: AppKeys.autoLiveActivity) as? Bool ?? true
    }

    /// Appelé à chaque frappe dans l'éditeur.
    func noteDidChange(_ note: Note) {
        note.modifiedAt = Date()
        guard !note.isBlank else { return }

        let snapshot = note.shared
        // Écriture immédiate dans l'App Group : le raccourci lit toujours le texte à jour.
        SharedNoteStore.save(snapshot)

        // Sauvegarde disque + rafraîchissement widget/Live Activity regroupés (anti-rebond).
        pendingCommit?.cancel()
        pendingCommit = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 700_000_000)
            guard !Task.isCancelled else { return }
            self?.commit(snapshot)
        }
    }

    /// Sauvegarde immédiate (bouton OK, sortie de l'éditeur, épinglage).
    func saveNow(_ note: Note) {
        pendingCommit?.cancel()
        pendingCommit = nil

        guard !note.isBlank else {
            try? modelContext?.save()
            return
        }
        let snapshot = note.shared
        SharedNoteStore.save(snapshot)
        commit(snapshot)
    }

    private func commit(_ snapshot: SharedNote) {
        try? modelContext?.save()
        WidgetCenter.shared.reloadAllTimelines()
        LiveActivityManager.shared.updateIfRunning(with: snapshot)
    }

    /// À appeler juste avant de supprimer une note. `remaining` = autres notes non vides, triées.
    func noteWillBeDeleted(_ note: Note, remaining: [Note]) {
        guard SharedNoteStore.load()?.id == note.uuid.uuidString else { return }

        if let next = remaining.first {
            let snapshot = next.shared
            SharedNoteStore.save(snapshot)
            LiveActivityManager.shared.updateIfRunning(with: snapshot)
        } else {
            SharedNoteStore.clear()
            LiveActivityManager.shared.endAll()
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// L'utilisateur quitte l'app.
    func sceneDidResignActive() {
        pendingCommit?.cancel()
        pendingCommit = nil
        try? modelContext?.save()
        WidgetCenter.shared.reloadAllTimelines()

        guard let last = SharedNoteStore.load() else { return }
        if Self.autoShowOnExit {
            LiveActivityManager.shared.present(last)
        } else {
            LiveActivityManager.shared.updateIfRunning(with: last)
        }
    }
}
