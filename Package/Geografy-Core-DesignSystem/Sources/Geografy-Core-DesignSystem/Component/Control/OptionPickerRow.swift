import Geografy_Core_Common
import SwiftUI

/// One setting in an options card: a title over a native segmented control, with an optional note below.
/// Long labels or accessibility text sizes get a menu instead, so no segment is ever truncated. A lone option shows
/// as the setting's value, since there's nothing to pick between.
public struct OptionPickerRow<Option: Hashable & Identifiable>: View {
    // MARK: - Style
    public enum Style {
        case segmented
        case menu
    }

    // MARK: - Properties
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @Binding private var selection: Option
    private let title: String
    private let options: [Option]
    private let style: Style
    private let note: String?
    private let label: (Option) -> String

    // MARK: - Init
    public init(
        _ title: String,
        selection: Binding<Option>,
        options: [Option],
        style: Style = .segmented,
        note: String? = nil,
        label: @escaping (Option) -> String
    ) {
        self.title = title
        _selection = selection
        self.options = options
        self.style = style
        self.note = note
        self.label = label
    }

    // MARK: - Body
    public var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
            if options.count == 1, let option = options.first {
                valueRow(option)
            } else if usesMenu {
                menuRow
            } else {
                titleText
                picker.pickerStyle(.segmented)
            }
            if let note {
                Text(note)
                    .font(DesignSystem.Font.caption)
                    .foregroundStyle(DesignSystem.Color.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .haptic(.selection, trigger: selection)
    }
}

// MARK: - Subviews
private extension OptionPickerRow {
    var titleText: some View {
        Text(title)
            .font(DesignSystem.Font.subheadline)
            .fontWeight(.semibold)
            .foregroundStyle(DesignSystem.Color.textPrimary)
    }

    var picker: some View {
        Picker(title, selection: $selection) {
            ForEach(options) { option in
                Text(label(option)).tag(option)
            }
        }
    }

    var menuRow: some View {
        titledRow {
            picker
                .pickerStyle(.menu)
                .labelsHidden()
                .tint(DesignSystem.Color.textSecondary)
        }
    }

    func valueRow(_ option: Option) -> some View {
        titledRow {
            Text(label(option))
                .font(DesignSystem.Font.subheadline)
                .foregroundStyle(DesignSystem.Color.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    /// The title with its control beside it, or under it at accessibility text sizes.
    func titledRow(@ViewBuilder trailing: () -> some View) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: DesignSystem.Spacing.xxs))
            : AnyLayout(HStackLayout(spacing: DesignSystem.Spacing.sm))
        return layout {
            titleText
            if !dynamicTypeSize.isAccessibilitySize {
                Spacer(minLength: DesignSystem.Spacing.xs)
            }
            trailing()
        }
    }
}

// MARK: - Helpers
private extension OptionPickerRow {
    var usesMenu: Bool {
        style == .menu || dynamicTypeSize.isAccessibilitySize
    }
}
