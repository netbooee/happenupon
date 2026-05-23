import SwiftUI
import StoreKit

struct PaywallView: View {
    @EnvironmentObject private var store: StoreService
    @Environment(\.dismiss) private var dismiss

    @State private var selectedProductID: String = StoreService.yearlyID
    @State private var isPurchasing = false
    @State private var errorMessage: String?

    // MARK: - Body

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Scrollable content
                ScrollView {
                    VStack(spacing: 0) {
                        heroSection
                            .padding(.bottom, 12)

                        featuresSection
                            .padding(.horizontal)
                            .padding(.bottom, 12)

                        if store.isLoading {
                            ProgressView()
                                .padding(.bottom, 12)
                        } else {
                            plansSection
                                .padding(.horizontal)
                                .padding(.bottom, 12)
                        }
                    }
                }

                // Pinned bottom area — always visible
                VStack(spacing: 10) {
                    if let error = errorMessage ?? store.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }

                    purchaseButton
                        .padding(.horizontal)

                    footerLinks
                }
                .padding(.top, 12)
                .padding(.bottom, 24)
                .background(.regularMaterial)
            }
            .navigationTitle("HappenUpon Pro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Maybe Later") { dismiss() }
                        .foregroundStyle(.secondary)
                }
            }
        }
        .interactiveDismissDisabled(isPurchasing)
        .task {
            if store.products.isEmpty {
                await store.loadProducts()
            }
            // Default to yearly if available
            if store.yearly != nil { selectedProductID = StoreService.yearlyID }
        }
    }

    // MARK: - Hero

    private var heroSection: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.40, green: 0.75, blue: 1.00),
                                     Color(red: 0.50, green: 0.40, blue: 0.95)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 64, height: 64)
                Text("✈️")
                    .font(.system(size: 32))
            }
            .padding(.top, 16)

            Text("Unlock Pro")
                .font(.title)
                .fontWeight(.bold)

            Text("Everything you need to travel smarter")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
    }

    // MARK: - Features

    private var featuresSection: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            proFeatureTile(emoji: "🗺️", title: "Unlimited Trips")
            proFeatureTile(emoji: "📧", title: "Email Auto-Parse")
            proFeatureTile(emoji: "☁️", title: "Trip Sharing")
            proFeatureTile(emoji: "📓", title: "Journal & Gallery")
        }
    }

    private func proFeatureTile(emoji: String, title: String) -> some View {
        HStack(spacing: 8) {
            Text(emoji)
                .font(.body)
            Text(title)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundStyle(.primary)
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 10))
    }

    // MARK: - Plans

    private var productsLoaded: Bool {
        store.yearly != nil || store.monthly != nil || store.lifetime != nil
    }

    private var plansSection: some View {
        VStack(spacing: 12) {
            if productsLoaded {
                // Live StoreKit products
                if let yearly = store.yearly {
                    PlanCard(
                        product: yearly,
                        badge: "Best Value",
                        isSelected: selectedProductID == StoreService.yearlyID
                    ) { selectedProductID = StoreService.yearlyID }
                }
                if let monthly = store.monthly {
                    PlanCard(
                        product: monthly,
                        badge: nil,
                        isSelected: selectedProductID == StoreService.monthlyID
                    ) { selectedProductID = StoreService.monthlyID }
                }
                if let lifetime = store.lifetime {
                    PlanCard(
                        product: lifetime,
                        badge: "One-Time",
                        isSelected: selectedProductID == StoreService.lifetimeID
                    ) { selectedProductID = StoreService.lifetimeID }
                }
            } else {
                // Fallback cards — shown when StoreKit hasn't loaded yet
                FallbackPlanCard(
                    title: "Yearly Pro",
                    price: "$19.99 / year · only $1.67/mo",
                    badge: "Best Value",
                    badgeColor: .green,
                    isSelected: selectedProductID == StoreService.yearlyID
                ) { selectedProductID = StoreService.yearlyID }

                FallbackPlanCard(
                    title: "Monthly Pro",
                    price: "$2.99 / month",
                    badge: nil,
                    badgeColor: .clear,
                    isSelected: selectedProductID == StoreService.monthlyID
                ) { selectedProductID = StoreService.monthlyID }

                FallbackPlanCard(
                    title: "Lifetime Pro",
                    price: "$39.99 one-time purchase",
                    badge: "One-Time",
                    badgeColor: .orange,
                    isSelected: selectedProductID == StoreService.lifetimeID
                ) { selectedProductID = StoreService.lifetimeID }
            }
        }
    }

    // MARK: - Purchase button

    private var selectedProduct: Product? {
        store.products.first { $0.id == selectedProductID }
    }

    private var purchaseButton: some View {
        Button {
            if let product = selectedProduct {
                Task { await doPurchase(product) }
            } else {
                // Products didn't load yet — reload then purchase
                Task {
                    isPurchasing = true
                    errorMessage = nil
                    await store.loadProducts()
                    if let product = store.products.first(where: { $0.id == selectedProductID }) {
                        await doPurchase(product)
                    } else {
                        errorMessage = "Unable to load products. Please check your connection and try again."
                        isPurchasing = false
                    }
                }
            }
        } label: {
            Group {
                if isPurchasing {
                    HStack { ProgressView().padding(.trailing, 4); Text("Processing…") }
                } else if let product = selectedProduct {
                    Text("Subscribe for \(product.displayPrice)")
                        .fontWeight(.semibold)
                } else if !productsLoaded {
                    // Fallback selected — show price from static data
                    Text(fallbackButtonLabel)
                        .fontWeight(.semibold)
                } else {
                    Text("Select a Plan")
                        .fontWeight(.semibold)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(isPurchasing)
    }

    private var fallbackButtonLabel: String {
        switch selectedProductID {
        case StoreService.yearlyID:   return "Subscribe for $19.99 / year"
        case StoreService.monthlyID:  return "Subscribe for $2.99 / month"
        case StoreService.lifetimeID: return "Purchase for $39.99"
        default: return "Select a Plan"
        }
    }

    private func doPurchase(_ product: Product) async {
        isPurchasing = true
        errorMessage = nil
        do {
            try await store.purchase(product)
            if store.isPro { dismiss() }
        } catch {
            errorMessage = error.localizedDescription
        }
        isPurchasing = false
    }

    // MARK: - Footer

    private var footerLinks: some View {
        VStack(spacing: 8) {
            Button("Restore Purchases") {
                Task {
                    await store.restore()
                    if store.isPro { dismiss() }
                }
            }
            .font(.footnote)
            .foregroundStyle(.secondary)

            HStack(spacing: 16) {
                Link("Privacy Policy",
                     destination: URL(string: "https://happenuponapp.netlify.app/privacy.html")!)
                Link("Terms of Use",
                     destination: URL(string: "https://happenuponapp.netlify.app/terms.html")!)
            }
            .font(.caption2)
            .foregroundStyle(.tertiary)

            Text("Subscriptions auto-renew until cancelled. Cancel anytime in Settings.")
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
        }
    }
}

// MARK: - Plan Card

private struct PlanCard: View {
    let product: Product
    let badge: String?
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                // Radio indicator
                Circle()
                    .strokeBorder(isSelected ? Color.accentColor : Color.secondary.opacity(0.4), lineWidth: 2)
                    .background(
                        Circle()
                            .fill(isSelected ? Color.accentColor : Color.clear)
                            .padding(4)
                    )
                    .frame(width: 22, height: 22)

                VStack(alignment: .leading, spacing: 2) {
                    Text(product.displayName)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                    Text(priceDetail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if let badge = badge {
                    Text(badge)
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(badgeColor.opacity(0.15), in: Capsule())
                        .foregroundStyle(badgeColor)
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(
                        isSelected ? Color.accentColor : Color.secondary.opacity(0.25),
                        lineWidth: isSelected ? 2 : 1
                    )
            )
            .background(
                isSelected ? Color.accentColor.opacity(0.06) : Color.clear,
                in: RoundedRectangle(cornerRadius: 14)
            )
        }
        .buttonStyle(.plain)
    }

    private var priceDetail: String {
        guard let sub = product.subscription else {
            return product.displayPrice  // Lifetime
        }
        let period = sub.subscriptionPeriod
        switch period.unit {
        case .month: return "\(product.displayPrice) / month"
        case .year:  return "\(product.displayPrice) / year · only \(yearlyPerMonth)/mo"
        default:     return product.displayPrice
        }
    }

    /// Rough per-month string for yearly plan (not localised — cosmetic only)
    private var yearlyPerMonth: String {
        guard let price = product.price as Decimal?,
              price > 0 else { return "" }
        let perMonth = (price / 12).rounded(scale: 2, roundingMode: .up)
        let fmt = NumberFormatter()
        fmt.numberStyle = .currency
        fmt.locale = product.priceFormatStyle.locale
        return fmt.string(from: perMonth as NSDecimalNumber) ?? ""
    }

    private var badgeColor: Color {
        badge == "Best Value" ? .green : .orange
    }
}

// MARK: - Fallback Plan Card (shown when StoreKit products haven't loaded)

private struct FallbackPlanCard: View {
    let title: String
    let price: String
    let badge: String?
    let badgeColor: Color
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                Circle()
                    .strokeBorder(isSelected ? Color.accentColor : Color.secondary.opacity(0.4), lineWidth: 2)
                    .background(Circle().fill(isSelected ? Color.accentColor : Color.clear).padding(4))
                    .frame(width: 22, height: 22)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                    Text(price)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if let badge {
                    Text(badge)
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(badgeColor.opacity(0.15), in: Capsule())
                        .foregroundStyle(badgeColor)
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(isSelected ? Color.accentColor : Color.secondary.opacity(0.25),
                                  lineWidth: isSelected ? 2 : 1)
            )
            .background(isSelected ? Color.accentColor.opacity(0.06) : Color.clear,
                        in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

private extension Decimal {
    func rounded(scale: Int, roundingMode: NSDecimalNumber.RoundingMode) -> Decimal {
        var result = Decimal()
        var value = self
        NSDecimalRound(&result, &value, scale, roundingMode)
        return result
    }
}
