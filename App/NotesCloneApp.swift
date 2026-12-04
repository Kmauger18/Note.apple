import SwiftUI
import SwiftData

@main
struct NotesCloneApp: App {
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            NotesListView()
        }
        .modelContainer(for: Note.self)
        .onChange(of: scenePhase) { oldPhase, newPhase in
            // Quand on quitte l'app : sauvegarde + affichage de la dernière note
            // sur l'écran verrouillé (la Live Activity doit être demandée
            // pendant la transition active → inactive, l'app étant encore visible).
            if oldPhase == .active && newPhase != .active {
                NoteSyncService.shared.sceneDidResignActive()
            }
        }
    }
}
