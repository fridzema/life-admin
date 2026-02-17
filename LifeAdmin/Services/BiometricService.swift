import Foundation
import LocalAuthentication
import SwiftUI

@Observable
final class BiometricService {
    private(set) var isAvailable = false
    var isVaultLocked = true
    var isLockEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: "vaultLockEnabled") }
        set { UserDefaults.standard.set(newValue, forKey: "vaultLockEnabled") }
    }

    init() {
        checkAvailability()
    }

    func checkAvailability() {
        let context = LAContext()
        var error: NSError?
        isAvailable = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }

    func authenticate() async -> Bool {
        let context = LAContext()
        context.localizedReason = "Unlock your document vault"

        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: "Access your document vault"
            )
            if success {
                await MainActor.run { isVaultLocked = false }
            }
            return success
        } catch {
            return false
        }
    }

    func lockVault() {
        isVaultLocked = true
    }
}
