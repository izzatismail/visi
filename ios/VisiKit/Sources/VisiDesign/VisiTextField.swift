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
    /// What the keyboard has in the field. The caller gets it once it is known not to be the Done key, and may
    /// shorten it, as at a length limit.
    @State private var typed: String

    public init(
        _ label: String, text: Binding<String>, placeholder: String? = nil, count: Int = 0, max: Int? = nil,
        message: String? = nil, error: Bool = false, multiline: Bool = false
    ) {
        self.label = label
        _text = text
        _typed = State(initialValue: text.wrappedValue)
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

    /// Each line break or tab becomes a space (ADR-004 rule 1).
    static func singleLine(_ text: String) -> String {
        String(text.map { $0.isNewline || $0 == "\t" ? " " : $0 })
    }

    /// Whether `new` is `old` with one line break put in place of nothing or of selected text, which is what the
    /// Done key does.
    static func isReturn(old: String, new: String) -> Bool {
        let before = Array(old)
        let after = Array(new)
        var start = 0
        while start < min(before.count, after.count) && before[start] == after[start] { start += 1 }
        var end = 0
        while end < min(before.count, after.count) - start
            && before[before.count - 1 - end] == after[after.count - 1 - end]
        {
            end += 1
        }
        let inserted = after[start..<after.count - end]
        return inserted.count == 1 && inserted.first?.isNewline == true
    }

    /// Takes a change made in the field.
    private func accept(old: String, new: String) {
        guard !multiline, new.contains(where: { $0.isNewline || $0 == "\t" }) else {
            if new != text { text = new }
            // The caller may have kept only part of it.
            if typed != text { typed = text }
            return
        }
        if Self.isReturn(old: old, new: new) {
            // The Done key: keep the words as they were, selected ones too, and close the keyboard.
            typed = old
            focused = false
        } else {
            typed = Self.singleLine(new)
        }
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
            if typed.isEmpty, let placeholder {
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
        TextField(String(), text: $typed, axis: .vertical)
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
            .onChange(of: typed) { old, new in accept(old: old, new: new) }
            .onChange(of: text) { _, new in
                if new != typed { typed = new }
            }
            .accessibilityLabel(error && below != nil ? "\(label). \(below ?? "")" : label)
            .accessibilityHint(typed.isEmpty ? placeholder ?? "" : "")
    }
}
