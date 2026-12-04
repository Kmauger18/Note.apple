import ActivityKit
import SwiftUI
import WidgetKit

/// Live Activity : écran verrouillé + Dynamic Island.
struct NoteLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: NoteActivityAttributes.self) { context in
            NoteLockScreenView(state: context.state)
                .activitySystemActionForegroundColor(Color.notesYellow)
                .widgetURL(context.state.deepLink)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label("Notes", systemImage: "note.text")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.notesYellow)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.modifiedAt, style: .time)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(context.state.title)
                            .font(.headline)
                            .lineLimit(1)
                        if !context.state.body.isEmpty {
                            Text(context.state.body)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(3)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 4)
                }
            } compactLeading: {
                Image(systemName: "note.text")
                    .foregroundStyle(Color.notesYellow)
            } compactTrailing: {
                Text(context.state.title)
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
                    .frame(maxWidth: 70)
            } minimal: {
                Image(systemName: "note.text")
                    .foregroundStyle(Color.notesYellow)
            }
            .widgetURL(context.state.deepLink)
            .keylineTint(Color.notesYellow)
        }
    }
}

struct NoteLockScreenView: View {
    let state: NoteActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "note.text")
                    .foregroundStyle(Color.notesYellow)
                Text("Dernière note")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                Text(state.modifiedAt, style: .time)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(state.title)
                .font(.headline)
                .lineLimit(1)

            if !state.body.isEmpty {
                Text(state.body)
                    .font(.subheadline)
                    .lineLimit(4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
    }
}
