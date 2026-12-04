import SwiftUI

struct NoteRowView: View {
    let note: Note

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(note.title)
                .font(.headline)
                .foregroundStyle(.primary)
                .lineLimit(1)

            HStack(spacing: 6) {
                Text(NoteDateFormatting.rowDate(note.modifiedAt))
                    .foregroundStyle(Color.primary.opacity(0.8))
                Text(note.previewLine)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .font(.subheadline)
        }
        .padding(.vertical, 3)
        .accessibilityElement(children: .combine)
    }
}
