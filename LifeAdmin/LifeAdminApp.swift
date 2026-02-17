import SwiftUI
import SwiftData

@main
struct LifeAdminApp: App {
    @State private var biometricService = BiometricService()
    @State private var navigationCoordinator = NavigationCoordinator()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(biometricService)
                .environment(navigationCoordinator)
                .onAppear {
                    navigationCoordinator.setupNotificationHandling()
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
