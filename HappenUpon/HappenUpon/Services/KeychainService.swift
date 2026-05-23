import Foundation
import Security

final class KeychainService {
    static let shared = KeychainService()
    private let vaultKey = "com.martinez.HappenUpon.vault"

    func saveVault(_ vault: TravelerVault) throws {
        let data = try JSONEncoder().encode(vault)
        let query: [CFString: Any] = [
            kSecClass:       kSecClassGenericPassword,
            kSecAttrAccount: vaultKey,
            kSecValueData:   data
        ]
        SecItemDelete(query as CFDictionary)
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw KeychainError.saveFailed(status)
        }
    }

    func loadVault() throws -> TravelerVault {
        let query: [CFString: Any] = [
            kSecClass:       kSecClassGenericPassword,
            kSecAttrAccount: vaultKey,
            kSecReturnData:  true,
            kSecMatchLimit:  kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound {
            return TravelerVault()
        }
        guard status == errSecSuccess, let data = result as? Data else {
            throw KeychainError.loadFailed(status)
        }
        return try JSONDecoder().decode(TravelerVault.self, from: data)
    }

    enum KeychainError: LocalizedError {
        case saveFailed(OSStatus)
        case loadFailed(OSStatus)

        var errorDescription: String? {
            switch self {
            case .saveFailed(let s): return "Keychain save failed: \(s)"
            case .loadFailed(let s): return "Keychain load failed: \(s)"
            }
        }
    }
}
