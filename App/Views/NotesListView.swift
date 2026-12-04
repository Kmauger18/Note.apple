import SwiftUI
import SwiftData
import UserNotifications
import WidgetKit

struct NotesListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Note.modifiedAt, order: .reverse) private var notes: [Note]

    @State private var path: [Note] = []
    @State private var searchText = ""
    @State private var liveActivityRunning = false
    @State private var showActivitiesDisabledAlert = false

    @AppStorage(AppKeys.autoLiveActivity) private var autoLiveActivity = true
    @AppStorage(AppKeys.didSeed) private var didSeed = false

    // MARK: - Données dérivées

    private var visibleNotes: [Note] {
        let openIDs = Set(path.map(\.uuid))
        return notes.filter { !$0.isBlank || openIDs.contains($0.uuid) }
    }

    private var filteredNotes: [Note] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return visibleNotes }
        return visibleNotes.filter { $0.content.localizedCaseInsensitiveContains(query) }
    }

    private var sections: [NoteSection] {
        NoteSection.build(from: filteredNotes)
    }

    private var countLabel: String {
        let count = notes.filter { !$0.isBlank }.count
        switch count {
        case 0: return "Aucune note"
        case 1: return "1 note"
        default: return "\(count) notes"
        }
    }

    // MARK: - Vue

    var body: some View {
        NavigationStack(path: $path) {
            List {
                ForEach(sections) { section in
                    Section {
                        ForEach(section.notes) { note in
                            NavigationLink(value: note) {
                                NoteRowView(note: note)
                            }
                            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                Button {
                                    togglePin(note)
                                } label: {
                                    Label(note.isPinned ? "Désépingler" : "Épingler",
                                          systemImage: note.isPinned ? "pin.slash.fill" : "pin.fill")
                                }
                                .tint(.orange)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    delete(note)
                                } label: {
                                    Label("Supprimer", systemImage: "trash.fill")
                                }
                            }
                            .contextMenu {
                                Button {
                                    togglePin(note)
                                } label: {
                                    Label(note.isPinned ? "Désépingler la note" : "Épingler la note",
                                          systemImage: note.isPinned ? "pin.slash" : "pin")
                                }
                                Button {
                                    pinToScreen(note)
                                } label: {
                                    Label("Épingler à l’écran", systemImage: "lock.iphone")
                                }
                                ShareLink(item: note.content) {
                                    Label("Partager", systemImage: "square.and.arrow.up")
                                }
                                Divider()
                                Button(role: .destructive) {
                                    delete(note)
                                } label: {
                                    Label("Supprimer", systemImage: "trash")
                                }
                            }
                        }
                    } header: {
                        Text(section.title)
                    }
                    .headerProminence(.increased)
                }
            }
            .listStyle(.insetGrouped)
            .overlay {
                if filteredNotes.isEmpty {
                    if searchText.isEmpty {
                        ContentUnavailableView(
                            "Aucune note",
                            systemImage: "note.text",
                            description: Text("Touchez \(Image(systemName: "square.and.pencil")) pour créer une note.")
                        )
                    } else {
                        ContentUnavailableView.search(text: searchText)
                    }
                }
            }
            .navigationTitle("Notes")
            .searchable(text: $searchText,
                        placement: .navigationBarDrawer(displayMode: .always),
                        prompt: "Rechercher")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Toggle(isOn: $autoLiveActivity) {
                            Label("Afficher en quittant l’app", systemImage: "lock.iphone")
                        }
                        if liveActivityRunning {
                            Button(role: .destructive) {
                                LiveActivityManager.shared.endAll()
                                liveActivityRunning = false
                            } label: {
                                Label("Retirer de l’écran verrouillé", systemImage: "pin.slash")
                            }
                        } else {
                            Button {
                                pinLastNoteToScreen()
                            } label: {
                                Label("Épingler la dernière note", systemImage: "pin")
                            }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }

                ToolbarItemGroup(placement: .bottomBar) {
                    Color.clear.frame(width: 28, height: 28)
                    Spacer()
                    Text(countLabel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(action: createNote) {
                        Image(systemName: "square.and.pencil")
                    }
                    .accessibilityLabel("Nouvelle note")
                }
            }
            .navigationDestination(for: Note.self) { note in
                NoteEditorView(note: note, onCreateNote: createNote, onDeleteNote: deleteFromEditor)
            }
            .alert("Activités en direct désactivées", isPresented: $showActivitiesDisabledAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Active-les dans Réglages › NotesClone › Activités en direct.")
            }
        }
        .tint(Color.notesYellow)
        .onAppear {
            NoteSyncService.shared.modelContext = modelContext
            seedIfNeeded()
            liveActivityRunning = LiveActivityManager.shared.isRunning
        }
        .onChange(of: path) { _, _ in
            liveActivityRunning = LiveActivityManager.shared.isRunning
            scheduleBlankNotesCleanup()
        }
        .onOpenURL(perform: handleDeepLink)
        .task {
            _ = try? await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound])
        }
    }

    // MARK: - Actions

    private func createNote() {
        let note = Note()
        modelContext.insert(note)
        path = [note]
    }

    private func togglePin(_ note: Note) {
        withAnimation {
            note.isPinned.toggle()
        }
        try? modelContext.save()
    }

    private func delete(_ note: Note) {
        let remaining = notes.filter { $0.uuid != note.uuid && !$0.isBlank }
        NoteSyncService.shared.noteWillBeDeleted(note, remaining: remaining)
        withAnimation {
            modelContext.delete(note)
        }
        try? modelContext.save()
        liveActivityRunning = LiveActivityManager.shared.isRunning
    }

    /// Suppression demandée depuis l'éditeur : on revient d'abord à la liste.
    private func deleteFromEditor(_ note: Note) {
        path.removeAll()
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 450_000_000)
            delete(note)
        }
    }

    private func pinToScreen(_ note: Note) {
        guard !note.isBlank else { return }
        NoteSyncService.shared.saveNow(note)
        if LiveActivityManager.shared.present(note.shared) {
            liveActivityRunning = true
        } else {
            showActivitiesDisabledAlert = true
        }
    }

    private func pinLastNoteToScreen() {
        guard let last = SharedNoteStore.load() ?? notes.first(where: { !$0.isBlank })?.shared else { return }
        if LiveActivityManager.shared.present(last) {
            liveActivityRunning = true
        } else {
            showActivitiesDisabledAlert = true
        }
    }

    /// Supprime les notes restées vides (créées puis abandonnées), une fois l'éditeur refermé.
    private func scheduleBlankNotesCleanup() {
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 800_000_000)
            let openIDs = Set(path.map(\.uuid))
            var didDelete = false
            for note in notes where note.isBlank && !openIDs.contains(note.uuid) {
                modelContext.delete(note)
                didDelete = true
            }
            if didDelete {
                try? modelContext.save()
            }
        }
    }

    private func handleDeepLink(_ url: URL) {
        guard url.scheme == "notesclone", url.host == "note" else { return }
        let id = url.lastPathComponent
        if let note = notes.first(where: { $0.uuid.uuidString == id }) {
            path = [note]
        }
    }

    private func seedIfNeeded() {
        guard !didSeed else { return }
        didSeed = true
        guard notes.isEmpty else { return }

        let welcome = Note(content: """
        Bienvenue dans Notes
        La première ligne devient automatiquement le titre, en gras.

        • Touchez le crayon en bas à droite pour créer une note.
        • Votre dernière note s’affiche sur l’écran verrouillé quand vous quittez l’app.
        • Ajoutez le widget « Dernière note » sur l’écran d’accueil ou verrouillé.
        • Dans Raccourcis, utilisez l’action « Afficher ma dernière note » (Toucher au dos, bouton Action…).
        """)
        modelContext.insert(welcome)
        try? modelContext.save()
        SharedNoteStore.save(welcome.shared)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
