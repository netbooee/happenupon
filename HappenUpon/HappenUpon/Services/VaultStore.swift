import Foundation
import Observation

@Observable
final class VaultStore {
    var vault: TravelerVault = TravelerVault()

    init() { reload() }

    func reload() {
        vault = (try? KeychainService.shared.loadVault()) ?? TravelerVault()
        vault.migrateIfNeeded()
    }

    func save() {
        try? KeychainService.shared.saveVault(vault)
    }
}
