import SwiftUI
import SwiftData

@main
struct LifeAdminApp: App {
    @State private var biometricService = BiometricService()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(biometricService)
                .onAppear {
                    Task {
                        await NotificationService.requestPermission()
                    }
                }
        }
        .modelContainer(for: [
            Obligation.self,
            Attachment.self,
            CompletionRecord.self
        ])
    }
}
