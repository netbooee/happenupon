import SwiftUI
import StoreKit

struct ChangePlanSheet: View {
    @EnvironmentObject private var store: StoreService
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme

    @State private var selectedID: String = ""
    @State private var isPurchasing = false
    @State private var errorMessage: String?

    // The product ID the user is currently on
    private var currentID: String {
        if store.purchasedIDs.contains(StoreService.lifetimeID) { return StoreService.lifetimeID }
        if store.purchasedIDs.contains(StoreService.yearlyID)   { return StoreService.yearlyID }
        return StoreService.monthlyID
    }

    private var isLifetime: Bool { currentID == StoreService.lifetimeID }

    private var selectedProduct: Product? {
        store.products.first { $0.id == selectedID }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                List {
                    // Current plan header
                    Section {
                        HStack(spacing: 12) {
                            Image(systemName: "star.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.yellow)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("HappenUpon Pro")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                Text(currentPlanLabel)
                                    .font(.caption)
                                    .foregroundStyle(theme.ink2)
                            }
                        }
                        .padding(.vertical, 2)
                    }

                    if isLifetime {
                        Section {
                            VStack(spacing: 8) {
                                Image(systemName: "infinity.circle.fill")
                                    .font(.largeTitle)
                                    .foregroundStyle(.orange)
                                Text("You have Lifetime access")
                                    .font(.headline)
                                Text("There's nothing to change — you're already on our best plan.")
                                    .font(.caption)
                                    .foregroundStyle(theme.ink2)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                        }
                    } else {
                        Section("Choose a plan") {
                            if store.isLoading {
                                HStack {
                                    Spacer()
                                    ProgressView()
                                    Spacer()
                                }
                            } else {
                                planRows
                            }
                        }

                        if let error = errorMessage {
                            Section {
                                Text(error)
                                    .font(.caption)
                                    .foregroundStyle(.red)
                            }
                        }
                    }

                    Section {
                        if let url = URL(string: "https://apps.apple.com/account/subscriptions") {
                            Link("Manage in App Store", destination: url)
                                .foregroundStyle(theme.ink2)
                        }
                    } footer: {
                        if !isLifetime {
                            Text("Switching plans takes effect at the end of your current billing period. Upgrades are applied immediately.")
                                .font(.caption2)
                        }
                    }
                }

                if !isLifetime {
                    // Pinned action button
                    VStack(spacing: 0) {
                        Divider().background(theme.divider)
                        switchButton
                            .padding(.horizontal)
                            .padding(.vertical, 12)
                            .padding(.bottom, 4)
                    }
                    .background(theme.bg)
                }
            }
            .scrollContentBackground(.hidden)
            .background(theme.bg)
            .navigationTitle("Change Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .task {
            if store.products.isEmpty { await store.loadProducts() }
            selectedID = currentID
        }
        .interactiveDismissDisabled(isPurchasing)
    }

    // MARK: - Plan rows

    @ViewBuilder
    private var planRows: some View {
        if let yearly = store.yearly {
            ChangePlanRow(
                product: yearly,
                isCurrent: currentID == StoreService.yearlyID,
                isSelected: selectedID == StoreService.yearlyID,
                badge: "Best Value"
            ) { selectedID = StoreService.yearlyID }
        }
        if let monthly = store.monthly {
            ChangePlanRow(
                product: monthly,
                isCurrent: currentID == StoreService.monthlyID,
                isSelected: selectedID == StoreService.monthlyID,
                badge: nil
            ) { selectedID = StoreService.monthlyID }
        }
        if let lifetime = store.lifetime {
            ChangePlanRow(
                product: lifetime,
                isCurrent: false,
                isSelected: selectedID == StoreService.lifetimeID,
                badge: "One-Time"
            ) { selectedID = StoreService.lifetimeID }
        }
    }

    // MARK: - Switch button

    private var switchButton: some View {
        Button {
            guard let product = selectedProduct, selectedID != currentID else { return }
            Task { await doSwitch(product) }
        } label: {
            Group {
                if isPurchasing {
                    HStack { ProgressView().tint(.white).padding(.trailing, 4); Text("Processing…") }
                } else if selectedID == currentID {
                    Text("Current Plan")
                } else if let product = selectedProduct {
                    Text("Switch to \(product.displayName) — \(product.displayPrice)")
                        .fontWeight(.semibold)
                } else {
                    Text("Select a Plan")
                }
            }
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(
                (isPurchasing || selectedID == currentID || selectedProduct == nil)
                    ? theme.accent.opacity(0.4) : theme.accent,
                in: Capsule()
            )
        }
        .buttonStyle(.plain)
        .disabled(isPurchasing || selectedID == currentID || selectedProduct == nil)
    }

    // MARK: - Helpers

    private var currentPlanLabel: String {
        switch currentID {
        case StoreService.lifetimeID: return "Lifetime — thanks for your support!"
        case StoreService.yearlyID:   return "Yearly subscription — active"
        case StoreService.monthlyID:  return "Monthly subscription — active"
        default:                      return "Active"
        }
    }

    private func doSwitch(_ product: Product) async {
        isPurchasing = true
        errorMessage = nil
        do {
            try await store.purchase(product)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
        isPurchasing = false
    }
}

// MARK: - Row

private struct ChangePlanRow: View {
    @Environment(\.theme) private var theme
    let product: Product
    let isCurrent: Bool
    let isSelected: Bool
    let badge: String?
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                // Radio
                ZStack {
                    Circle()
                        .strokeBorder(isSelected ? theme.accent : theme.ink3.opacity(0.4), lineWidth: 2)
                    if isSelected {
                        Circle()
                            .fill(theme.accent)
                            .padding(4)
                    }
                }
                .frame(width: 22, height: 22)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(product.displayName)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(theme.ink)
                        if isCurrent {
                            Text("CURRENT")
                                .font(.caption2)
                                .fontWeight(.bold)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.green.opacity(0.15), in: Capsule())
                                .foregroundStyle(.green)
                        }
                    }
                    Text(priceDetail)
                        .font(.caption)
                        .foregroundStyle(theme.ink2)
                }

                Spacer()

                if let badge, !isCurrent {
                    Text(badge)
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(badgeColor.opacity(0.15), in: Capsule())
                        .foregroundStyle(badgeColor)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var priceDetail: String {
        guard let sub = product.subscription else { return product.displayPrice }
        switch sub.subscriptionPeriod.unit {
        case .month: return "\(product.displayPrice) / month"
        case .year:  return "\(product.displayPrice) / year"
        default:     return product.displayPrice
        }
    }

    private var badgeColor: Color { badge == "Best Value" ? .green : .orange }
}
