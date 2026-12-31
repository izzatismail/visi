import SwiftUI

/// A text field with its label, and below it a counter and message, for example "25 / 80" or
/// "0 / 80. Enter a goal to save.". The caller counts and limits the text (ADR-004); without `max` there is no
/// counter. With `error`, the border and message use the danger colour and VoiceOver reads them with the field.
public struct VisiTextField: View {
    @Binding private var text: String
    private let label: String
    private let placeholder: String?
    private let count: Int
    private let max: Int?
    private let message: String?
    private let error: Bool
    private let multiline: Bool
    @FocusState private var focused: Bool

    public init(
        _ label: String, text: Binding<String>, placeholder: String? = nil, count: Int = 0, max: Int? = nil,
        message: String? = nil, error: Bool = false, multiline: Bool = false
    ) {
        self.label = label
        _text = text
        self.placeholder = placeholder
        self.count = count
        self.max = max
        self.message = message
        self.error = error
        self.multiline = multiline
    }

    private var below: String? {
        let parts = [max.map { "\(count) / \($0)" }, message].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: VisiSpace.xs) {
            Text(label)
                .visiText(.label)
                .foregroundStyle(VisiColor.textMuted)
                .accessibilityHidden(true)
            field
            if let below {
                Text(below)
                    .visiText(.caption)
                    .foregroundStyle(error ? VisiColor.danger : VisiColor.textMuted)
                    // In the error state VoiceOver reads this line with the field, so not a second time here.
                    .accessibilityHidden(error)
            }
        }
    }

    private var field: some View {
        ZStack(alignment: .topLeading) {
            // Our own placeholder: the field's prompt is cut off at large text sizes instead of wrapping (GEN-4).
            if text.isEmpty, let placeholder {
                Text(placeholder)
                    .visiText(.body)
                    .foregroundStyle(VisiColor.textMuted)
                    .accessibilityHidden(true)
            }
            input
        }
        .padding(.horizontal, VisiSpace.m)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, minHeight: VisiSize.touch, alignment: .leading)
        .background(VisiColor.surface, in: .rect(cornerRadius: VisiRadius.card))
        .overlay {
            RoundedRectangle(cornerRadius: VisiRadius.card)
                .strokeBorder(
                    error ? VisiColor.danger : focused ? VisiColor.primary : VisiColor.outline,
                    lineWidth: VisiSize.cardBorder)
        }
        .contentShape(.rect)
        .onTapGesture { focused = true }
    }

    private var input: some View {
        // A single-line field still wraps what is shown; it only has no return key.
        // No title: a vertical field draws it as a placeholder. The accessibility label below names the field.
        TextField(String(), text: $text, axis: .vertical)
            .labelsHidden()
            .textFieldStyle(.plain)
            .visiText(.body)
            .foregroundStyle(VisiColor.text)
            .tint(VisiColor.primary)
            #if os(iOS)
                .textInputAutocapitalization(.sentences)
            #endif
            .submitLabel(multiline ? .return : .done)
            .focused($focused)
            .onChange(of: text) { old, new in
                guard !multiline, new.contains(where: \.isNewline) else { return }
                if new.count == old.count + 1 {
                    // The Done key: keep the words as they were and close the keyboard.
                    text = old
                    focused = false
                } else {
                    text = new.split(whereSeparator: \.isNewline).joined(separator: " ")
                }
            }
            .accessibilityLabel(error && below != nil ? "\(label). \(below ?? "")" : label)
            .accessibilityHint(text.isEmpty ? placeholder ?? "" : "")
    }
}
