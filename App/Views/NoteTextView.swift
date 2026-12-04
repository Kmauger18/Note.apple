import SwiftUI
import UIKit

/// Éditeur basé sur UITextView : la première ligne est automatiquement en gras (titre), façon Notes.
struct NoteTextView: UIViewRepresentable {
    @Binding var text: String
    @Binding var isFocused: Bool
    var onChange: () -> Void

    // MARK: - Styles

    static let titleFont = UIFont.systemFont(ofSize: 28, weight: .bold)

    static var bodyFont: UIFont {
        UIFont.preferredFont(forTextStyle: .body)
    }

    static var titleAttributes: [NSAttributedString.Key: Any] {
        let paragraph = NSMutableParagraphStyle()
        paragraph.paragraphSpacing = 6
        return [
            .font: titleFont,
            .foregroundColor: UIColor.label,
            .paragraphStyle: paragraph
        ]
    }

    static var bodyAttributes: [NSAttributedString.Key: Any] {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 2
        return [
            .font: bodyFont,
            .foregroundColor: UIColor.label,
            .paragraphStyle: paragraph
        ]
    }

    // MARK: - UIViewRepresentable

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.delegate = context.coordinator
        textView.backgroundColor = .systemBackground
        textView.textColor = .label
        textView.tintColor = UIColor(red: 0.961, green: 0.737, blue: 0.0, alpha: 1)
        textView.font = Self.bodyFont
        textView.alwaysBounceVertical = true
        textView.keyboardDismissMode = .interactive
        textView.textContainerInset = UIEdgeInsets(top: 12, left: 16, bottom: 40, right: 16)
        textView.textContainer.lineFragmentPadding = 0
        textView.autocorrectionType = .default
        textView.autocapitalizationType = .sentences
        textView.dataDetectorTypes = []
        textView.text = text
        Self.applyStyle(to: textView)
        return textView
    }

    func updateUIView(_ textView: UITextView, context: Context) {
        context.coordinator.parent = self

        if textView.text != text {
            textView.text = text
            Self.applyStyle(to: textView)
        }

        if isFocused && !textView.isFirstResponder {
            DispatchQueue.main.async {
                textView.becomeFirstResponder()
            }
        } else if !isFocused && textView.isFirstResponder {
            DispatchQueue.main.async {
                textView.resignFirstResponder()
            }
        }
    }

    // MARK: - Mise en forme

    static func applyStyle(to textView: UITextView) {
        // Ne pas toucher au texte pendant une composition (saisie en cours d'un caractère composé).
        guard textView.markedTextRange == nil else { return }

        let storage = textView.textStorage
        let string = storage.string as NSString
        let fullRange = NSRange(location: 0, length: string.length)
        let newline = string.rangeOfCharacter(from: .newlines)
        let titleLength = newline.location == NSNotFound ? string.length : newline.location

        storage.beginEditing()
        storage.setAttributes(bodyAttributes, range: fullRange)
        if titleLength > 0 {
            storage.setAttributes(titleAttributes, range: NSRange(location: 0, length: titleLength))
        }
        storage.endEditing()

        updateTypingAttributes(textView)
    }

    static func updateTypingAttributes(_ textView: UITextView) {
        let string = (textView.text ?? "") as NSString
        let newline = string.rangeOfCharacter(from: .newlines)
        let isInTitle = newline.location == NSNotFound || textView.selectedRange.location <= newline.location
        textView.typingAttributes = isInTitle ? titleAttributes : bodyAttributes
    }

    // MARK: - Coordinator

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: NoteTextView

        init(_ parent: NoteTextView) {
            self.parent = parent
        }

        func textViewDidChange(_ textView: UITextView) {
            NoteTextView.applyStyle(to: textView)
            parent.text = textView.text ?? ""
            parent.onChange()
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            NoteTextView.updateTypingAttributes(textView)
        }

        func textViewDidBeginEditing(_ textView: UITextView) {
            if !parent.isFocused {
                parent.isFocused = true
            }
        }

        func textViewDidEndEditing(_ textView: UITextView) {
            if parent.isFocused {
                parent.isFocused = false
            }
        }
    }
}
