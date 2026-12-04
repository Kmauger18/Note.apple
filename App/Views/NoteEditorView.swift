import SwiftUI
import SwiftData

struct NoteEditorView: View {
    @Bindable var note: Note
    var onCreateNote: () -> Void
    var onDeleteNote: (Note) -> Void

    @State private var isFocused: Bool
    @State private var isOnLockScreen = false
    @State private var isDeleted = false
    @State private var showActivitiesDisabledAlert = false
    @State private var showDeleteConfirmation = false

    init(note: Note, onCreateNote: @escaping () -> Void, onDeleteNote: @escaping (Note) -> Void) {
        _note = Bindable(wrappedValue: note)
        self.onCreateNote = onCreateNote
        self.onDeleteNote = onDeleteNote
        _isFocused = State(initialValue: NoteText.isBlank(note.content))
    }

    var body: some View {
        NoteTextView(text: $note.content, isFocused: $isFocused) {
            NoteSyncService.shared.noteDidChange(note)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                ShareLink(item: note.content) {
                    Image(systemName: "square.and.arrow.up")
                }
                .disabled(note.isBlank)

                Menu {
                    Button {
                        toggleLockScreen()
                    } label: {
                        if isOnLockScreen {
                            Label("Retirer de l’écran", systemImage: "pin.slash")
                        } else {
                            Label("Épingler à l’écran", systemImage: "lock.iphone")
                        }
                    }
                    .disabled(note.isBlank && !isOnLockScreen)

                    Button {
                        note.isPinned.toggle()
                        NoteSyncService.shared.saveNow(note)
                    } label: {
                        if note.isPinned {
                            Label("Désépingler la note", systemImage: "pin.slash")
                        } else {
                            Label("Épingler la note", systemImage: "pin")
                        }
                    }

                    Divider()

                    Button(role: .destructive) {
                        showDeleteConfirmation = true
                    } label: {
                        Label("Supprimer", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }

                if isFocused {
                    Button("OK") {
                        isFocused = false
                        NoteSyncService.shared.saveNow(note)
                    }
                    .fontWeight(.semibold)
                }
            }

            ToolbarItemGroup(placement: .bottomBar) {
                Button {
                    toggleLockScreen()
                } label: {
                    Image(systemName: isOnLockScreen ? "pin.slash.fill" : "pin")
                }
                .accessibilityLabel(isOnLockScreen ? "Retirer de l’écran" : "Épingler à l’écran")
                .disabled(note.isBlank && !isOnLockScreen)

                Spacer()

                Text(NoteDateFormatting.editorDate(note.modifiedAt))
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                Button {
                    NoteSyncService.shared.saveNow(note)
                    onCreateNote()
                } label: {
                    Image(systemName: "square.and.pencil")
                }
                .accessibilityLabel("Nouvelle note")
            }
        }
        .onAppear {
            isOnLockScreen = LiveActivityManager.shared.isRunning
        }
        .onDisappear {
            guard !isDeleted else { return }
            NoteSyncService.shared.saveNow(note)
        }
        .alert("Activités en direct désactivées", isPresented: $showActivitiesDisabledAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Active-les dans Réglages › NotesClone › Activités en direct.")
        }
        .confirmationDialog("Supprimer cette note ?", isPresented: $showDeleteConfirmation, titleVisibility: .visible) {
            Button("Supprimer la note", role: .destructive) {
                isDeleted = true
                isFocused = false
                onDeleteNote(note)
            }
            Button("Annuler", role: .cancel) {}
        }
    }

    private func toggleLockScreen() {
        if isOnLockScreen {
            LiveActivityManager.shared.endAll()
            isOnLockScreen = false
            return
        }
        guard !note.isBlank else { return }
        NoteSyncService.shared.saveNow(note)
        if LiveActivityManager.shared.present(note.shared) {
            isOnLockScreen = true
        } else {
            showActivitiesDisabledAlert = true
        }
    }
}
