import SwiftUI

struct SettingsView: View {
    @Environment(BiometricService.self) private var biometricService

    @AppStorage("defaultReminder30") private var reminder30 = true
    @AppStorage("defaultReminder7") private var reminder7 = true
    @AppStorage("defaultReminder1") private var reminder1 = true

    var body: some View {
        Form {
            if biometricService.isAvailable {
                Section("Security") {
                    @Bindable var service = biometricService
                    Toggle("Lock Vault with Face ID", isOn: $service.isLockEnabled)
                }
            }

            Section {
                Toggle("30 days before", isOn: $reminder30)
                Toggle("7 days before", isOn: $reminder7)
                Toggle("1 day before", isOn: $reminder1)
            } header: {
                Text("Default Reminders")
            } footer: {
                Text("These defaults apply to new obligations. Existing obligations keep their settings.")
            }

            Section("About") {
                LabeledContent("Version", value: "1.0.0")
            }
        }
        .navigationTitle("Settings")
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .environment(BiometricService())
}
