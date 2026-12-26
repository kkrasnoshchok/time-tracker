import SwiftUI

/// Calm one-line failure notice. It has no timer and no dismiss: the owner
/// removes it (like conditionally rendering `{error && <ErrorStrip/>}`).
/// The optional action is a `(label, handler)` pair, like a `{label, onClick}` prop.
struct ErrorStrip: View {
    private let message: String
    private let action: (label: String, handler: () -> Void)?
    /// Danger ink on danger-soft, for a rule the input breaks (palette errors, P5); calm ink otherwise.
    private let isDanger: Bool

    init(_ message: String, isDanger: Bool = false, action: (label: String, handler: () -> Void)? = nil) {
        self.message = message
        self.isDanger = isDanger
        self.action = action
    }

    var body: some View {
        HStack(spacing: Space.x2) {
            Image(systemName: "exclamationmark.circle")
                .imageScale(.medium)
                .foregroundStyle(isDanger ? Color.danger : Color.textPrimary)
                .accessibilityHidden(true)
            Text(message)
                .typeRole(.body)
                .foregroundStyle(isDanger ? Color.danger : Color.textPrimary)
                .lineLimit(1)
                .help(message)
            Spacer(minLength: Space.x2)
            if let action {
                Button(action.label, action: action.handler)
                    .buttonStyle(.secondary)
                    .fixedSize()
            }
        }
        .padding(.horizontal, Space.x3)
        .padding(.vertical, Space.x2)
        .background(isDanger ? Color.dangerSoft : Color.surfaceInset, in: RoundedRectangle(cornerRadius: Radius.input))
    }
}
