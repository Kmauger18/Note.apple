# NotesClone

Clone de l'app Notes d'Apple en SwiftUI (iOS 17+) avec :

- liste groupée (Épinglées, Aujourd'hui, Hier, 7 / 30 jours, mois, années), recherche, glisser pour épingler / supprimer ;
- éditeur fluide : la première ligne passe automatiquement en titre gras ;
- sauvegarde locale SwiftData + copie de la note active dans l'App Group `group.com.monapp.notes` à chaque modification ;
- widget « Dernière note » (écran d'accueil petit/moyen/grand, écran verrouillé rectangle/ligne/cercle) ;
- Live Activity (écran verrouillé + Dynamic Island) lancée en quittant l'app ou via « Épingler à l'écran » ;
- action Raccourcis « Afficher ma dernière note » (Toucher au dos, bouton Action, Siri), qui renvoie aussi le texte pour l'enchaîner avec d'autres actions.

## Arborescence

```
project.yml                     XcodeGen
.github/workflows/build.yml     CI → NotesClone.ipa non signé
App/                            cible application
  NotesCloneApp.swift
  Models/Note.swift, NoteSection.swift
  Views/NotesListView.swift, NoteEditorView.swift, NoteRowView.swift, NoteTextView.swift
  Services/NoteSyncService.swift, LiveActivityManager.swift, AppKeys.swift
  Intents/ShowLastNoteIntent.swift
  Info.plist, NotesClone.entitlements, Assets.xcassets
Shared/                         compilé dans l'app ET l'extension
  SharedNoteStore.swift, NoteActivityAttributes.swift, NoteText.swift, NotesTheme.swift
Widget/                         extension WidgetKit / ActivityKit
  NotesWidgetBundle.swift, LastNoteWidget.swift, NoteLiveActivity.swift
  Info.plist, NotesWidget.entitlements
```

## Build

En local (Mac) : `brew install xcodegen && xcodegen generate && open NotesClone.xcodeproj`

Via GitHub : pousse le dépôt, l'action **Build unsigned IPA** produit l'artifact `NotesClone-unsigned-ipa`.

## Sideloadly

- Avec un Apple ID gratuit, l'app + son widget comptent pour 2 App IDs (limite 10/semaine, 3 apps actives).
- Les identifiants d'App Group sont uniques chez Apple : si `group.com.monapp.notes` est refusé, remplace-le
  par un identifiant à toi (ex. `group.com.kmauger.notes`) dans `Shared/SharedNoteStore.swift`
  et les deux fichiers `.entitlements`, puis relance le build.
- Si l'App Group n'est pas accordé à la signature, l'app marche mais le widget, la Live Activity et le raccourci restent vides.

## Bon à savoir

- iOS garde une Live Activity active 8 h maximum (puis 4 h de plus sur l'écran verrouillé) ; elle se relance à la prochaine sortie de l'app.
- Réglage « Afficher en quittant l'app » dans le menu ⋯ de la liste.
