import Combine
import StoreKit
import SwiftUI

@MainActor
final class StoreService: ObservableObject {

    static let shared = StoreService()

    // MARK: - Published state

    @Published private(set) var products: [Product] = []
    @Published private(set) var purchasedIDs: Set<String> = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    // MARK: - Product IDs

    static let monthlyID  = "happenupon.pro.monthly"
    static let yearlyID   = "happenupon.pro.yearly"
    static let lifetimeID = "happenupon.pro.lifetime"

    private let allIDs: Set<String> = [monthlyID, yearlyID, lifetimeID]

    // MARK: - Computed

    #if DEBUG
    /// Debug-only override — forces Pro mode without a real purchase.
    /// Persisted in UserDefaults so it survives app restarts during testing.
    @Published var debugForceProEnabled: Bool = UserDefaults.standard.bool(forKey: "debugForceProEnabled") {
        didSet { UserDefaults.standard.set(debugForceProEnabled, forKey: "debugForceProEnabled") }
    }
    var isPro: Bool { debugForceProEnabled || !purchasedIDs.isEmpty }
    #else
    var isPro: Bool { !purchasedIDs.isEmpty }
    #endif

    var monthly:  Product? { products.first { $0.id == Self.monthlyID } }
    var yearly:   Product? { products.first { $0.id == Self.yearlyID } }
    var lifetime: Product? { products.first { $0.id == Self.lifetimeID } }

    // MARK: - Init

    private var transactionTask: Task<Void, Never>?

    init() {
        transactionTask = Task { await listenForTransactions() }
        Task {
            await loadProducts()
            await refreshEntitlements()
        }
    }

    deinit { transactionTask?.cancel() }

    // MARK: - Load products

    func loadProducts() async {
        isLoading = true
        print("🛒 Loading products for IDs: \(allIDs)")
        do {
            products = try await Product.products(for: allIDs)
            print("🛒 Loaded \(products.count) products: \(products.map(\.id))")
        } catch {
            print("🛒 Error loading products: \(error)")
            errorMessage = "Couldn't load products: \(error.localizedDescription)"
        }
        isLoading = false
    }

    // MARK: - Purchase

    func purchase(_ product: Product) async throws {
        let result = try await product.purchase()
        switch result {
        case .success(let verification):
            let transaction = try verified(verification)
            await refreshEntitlements()
            await transaction.finish()
        case .userCancelled:
            break
        case .pending:
            errorMessage = "Purchase is pending approval."
        @unknown default:
            break
        }
    }

    // MARK: - Restore

    func restore() async {
        isLoading = true
        do {
            try await AppStore.sync()
            await refreshEntitlements()
        } catch {
            errorMessage = "Restore failed: \(error.localizedDescription)"
        }
        isLoading = false
    }

    // MARK: - Entitlements

    func refreshEntitlements() async {
        var active: Set<String> = []
        for await result in Transaction.currentEntitlements {
            if let transaction = try? verified(result) {
                active.insert(transaction.productID)
            }
        }
        purchasedIDs = active
    }

    // MARK: - Transaction listener

    private func listenForTransactions() async {
        for await result in Transaction.updates {
            if let transaction = try? verified(result) {
                await refreshEntitlements()
                await transaction.finish()
            }
        }
    }

    // MARK: - Verification

    private func verified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified: throw StoreError.failedVerification
        case .verified(let value): return value
        }
    }
}

enum StoreError: LocalizedError {
    case failedVerification
    var errorDescription: String? { "Purchase verification failed." }
}
