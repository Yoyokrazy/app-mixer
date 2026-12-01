import SwiftUI

enum RowStyle: String, CaseIterable, Identifiable {
    case compact
    case standard

    static let storageKey = "rowStyle"

    var id: Self { self }

    var title: String {
        switch self {
        case .compact: "Compact"
        case .standard: "Standard"
        }
    }
}

/// Flyout shown from the gear button; deliberately a popover rather than a Settings window.
struct SettingsView: View {
    let loginItem: LoginItem
    @AppStorage(RowStyle.storageKey) private var rowStyle: RowStyle = .compact

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Layout")
                .font(.subheadline.weight(.semibold))

            Picker("Layout", selection: $rowStyle) {
                ForEach(RowStyle.allCases) { style in
                    Text(style.title).tag(style)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            Text(rowStyle == .compact ? "One line per app; hover an icon for its name." : "Shows each app's name above its slider.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Divider()

            Toggle(isOn: Binding(get: { loginItem.isEnabled }, set: { loginItem.setEnabled($0) })) {
                Text("Launch at login")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(.switch)
            .controlSize(.mini)

            if loginItem.needsApproval {
                Text("Waiting for approval. Allow App Mixer under Login Items in System Settings.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Open Login Items") { loginItem.openSettings() }
                    .controlSize(.small)
            } else if let error = loginItem.lastError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .frame(width: 220)
        .onAppear { loginItem.refresh() }
    }
}
