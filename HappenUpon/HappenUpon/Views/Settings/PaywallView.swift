import SwiftUI
import StoreKit

struct PaywallView: View {
    @EnvironmentObject private var store: StoreService
    @Environment(\.dismiss)  private var dismiss
    @Environment(\.theme)    private var theme

    @State private var selectedProductID: String = StoreService.yearlyID
    @State private var isPurchasing = false
    @State private var errorMessage: String?

    // MARK: - Body

    var body: some View {
        ZStack(alignment: .topTrailing) {
            theme.bg.ignoresSafeArea()

            VStack(spacing: 0) {
                // Scrollable content
                ScrollView {
                    VStack(spacing: 0) {
                        heroSection
                            .padding(.bottom, 24)

                        plansSection
                            .padding(.horizontal, 16)
                            .padding(.bottom, 16)

                        featuresCard
                            .padding(.horizontal, 16)
                            .padding(.bottom, 24)
                    }
                    .padding(.top, 56)   // clear close button
                }

                // Pinned CTA footer
                ctaFooter
            }

            // Close button — top trailing
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(theme.ink2)
                    .frame(width: 32, height: 32)
                    .background(theme.surfaceAlt, in: Circle())
            }
            .padding(.top, 16)
            .padding(.trailing, 16)
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(isPurchasing)
        .task {
            if store.products.isEmpty { await store.loadProducts() }
            if store.yearly != nil { selectedProductID = StoreService.yearlyID }
        }
    }

    // MARK: - Hero

    private var heroSection: some View {
        VStack(spacing: 12) {
            // Gradient sparkle icon
            ZStack {
                RoundedRectangle(cornerRadius: 18)
                    .fill(
                        LinearGradient(
                            colors: [theme.accent, theme.accent.opacity(0.6)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 64, height: 64)
                Image(systemName: "sparkles")
                    .font(.system(size: 28, weight: .medium))
                    .foregroundStyle(.white)
            }
            .shadow(color: theme.accent.opacity(0.35), radius: 12, y: 6)

            Text("Travel without limits.")
                .font(.system(size: 30, weight: .bold))
                .tracking(-0.6)
                .foregroundStyle(theme.ink)
                .multilineTextAlignment(.center)

            Text("Unlimited trips, automatic booking parsing,\ndocument vault, and PDF export.")
                .font(.system(size: 15))
                .foregroundStyle(theme.ink2)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.horizontal, 24)
        }
    }

    // MARK: - Plans

    private var productsLoaded: Bool {
        store.yearly != nil || store.monthly != nil || store.lifetime != nil
    }

    private var plansSection: some View {
        VStack(spacing: 10) {
            if productsLoaded {
                if let yearly = store.yearly {
                    PlanCardV2(
                        id: StoreService.yearlyID,
                        title: yearly.displayName,
                        subtitle: yearlySubtitle(yearly),
                        price: yearly.displayPrice,
                        badge: "BEST VALUE",
                        isSelected: selectedProductID == StoreService.yearlyID,
                        theme: theme
                    ) { selectedProductID = StoreService.yearlyID }
                }
                if let monthly = store.monthly {
                    PlanCardV2(
                        id: StoreService.monthlyID,
                        title: monthly.displayName,
                        subtitle: "Billed monthly",
                        price: monthly.displayPrice + " /mo",
                        badge: nil,
                        isSelected: selectedProductID == StoreService.monthlyID,
                        theme: theme
                    ) { selectedProductID = StoreService.monthlyID }
                }
                if let lifetime = store.lifetime {
                    PlanCardV2(
                        id: StoreService.lifetimeID,
                        title: lifetime.displayName,
                        subtitle: "Pay once, own forever",
                        price: lifetime.displayPrice,
                        badge: "ONE-TIME",
                        isSelected: selectedProductID == StoreService.lifetimeID,
                        theme: theme
                    ) { selectedProductID = StoreService.lifetimeID }
                }
            } else {
                // Fallback when StoreKit hasn't loaded
                PlanCardV2(
                    id: StoreService.yearlyID,
                    title: "Yearly Pro",
                    subtitle: "Only $1.67 / month",
                    price: "$19.99 /yr",
                    badge: "BEST VALUE",
                    isSelected: selectedProductID == StoreService.yearlyID,
                    theme: theme
                ) { selectedProductID = StoreService.yearlyID }

                PlanCardV2(
                    id: StoreService.monthlyID,
                    title: "Monthly Pro",
                    subtitle: "Billed monthly",
                    price: "$2.99 /mo",
                    badge: nil,
                    isSelected: selectedProductID == StoreService.monthlyID,
                    theme: theme
                ) { selectedProductID = StoreService.monthlyID }

                PlanCardV2(
                    id: StoreService.lifetimeID,
                    title: "Lifetime Pro",
                    subtitle: "Pay once, own forever",
                    price: "$39.99",
                    badge: "ONE-TIME",
                    isSelected: selectedProductID == StoreService.lifetimeID,
                    theme: theme
                ) { selectedProductID = StoreService.lifetimeID }
            }
        }
    }

    private func yearlySubtitle(_ product: Product) -> String {
        guard let price = product.price as Decimal?, price > 0 else {
            return "Billed annually"
        }
        var result = Decimal()
        var val = price / 12
        NSDecimalRound(&result, &val, 2, .up)
        let fmt = NumberFormatter()
        fmt.numberStyle = .currency
        fmt.locale = product.priceFormatStyle.locale
        let perMonth = fmt.string(from: result as NSDecimalNumber) ?? ""
        return "Only \(perMonth) / month"
    }

    // MARK: - Features card

    private let features: [(String, String)] = [
        ("infinity",       "Unlimited trips"),
        ("envelope.open",  "Auto-parse booking emails"),
        ("person.2",       "Share trips with others"),
        ("lock.fill",      "Encrypted document vault"),
        ("doc.text",       "PDF export"),
    ]

    private var featuresCard: some View {
        VStack(spacing: 0) {
            ForEach(Array(features.enumerated()), id: \.offset) { idx, feature in
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(theme.accent.opacity(0.12))
                            .frame(width: 24, height: 24)
                        Image(systemName: feature.0)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(theme.accent)
                    }
                    Text(feature.1)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(theme.ink)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)

                if idx < features.count - 1 {
                    Divider().padding(.leading, 50)
                }
            }
        }
        .background(theme.surface, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(theme.divider, lineWidth: 0.5))
    }

    // MARK: - CTA footer

    private var ctaFooter: some View {
        VStack(spacing: 0) {
            // Top separator with gradient fade
            LinearGradient(
                colors: [theme.bg.opacity(0), theme.bg],
                startPoint: .top, endPoint: .bottom
            )
            .frame(height: 20)

            VStack(spacing: 8) {
                if let error = errorMessage ?? store.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                // Main purchase button
                Button {
                    if let product = selectedProduct {
                        Task { await doPurchase(product) }
                    } else {
                        Task {
                            isPurchasing = true
                            errorMessage = nil
                            await store.loadProducts()
                            if let product = store.products.first(where: { $0.id == selectedProductID }) {
                                await doPurchase(product)
                            } else {
                                errorMessage = "Unable to load products. Check your connection."
                                isPurchasing = false
                            }
                        }
                    }
                } label: {
                    Group {
                        if isPurchasing {
                            HStack(spacing: 8) {
                                ProgressView().tint(.white)
                                Text("Processing…")
                            }
                        } else {
                            Text(ctaLabel)
                                .font(.system(size: 16, weight: .bold))
                        }
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        Capsule().fill(theme.accent.opacity(isPurchasing ? 0.6 : 1))
                    )
                }
                .buttonStyle(.plain)
                .disabled(isPurchasing)
                .padding(.horizontal, 16)
                .animation(.easeInOut(duration: 0.18), value: selectedProductID)

                // Fine print
                HStack(spacing: 16) {
                    Button("Restore Purchases") {
                        Task { await store.restore(); if store.isPro { dismiss() } }
                    }
                    .font(.system(size: 12))
                    .foregroundStyle(theme.ink2)

                    Link("Privacy", destination: URL(string: "https://happenuponapp.netlify.app/privacy.html")!)
                        .font(.system(size: 12))
                        .foregroundStyle(theme.ink2)

                    Link("Terms", destination: URL(string: "https://happenuponapp.netlify.app/terms.html")!)
                        .font(.system(size: 12))
                        .foregroundStyle(theme.ink2)
                }

                Text("Auto-renews · cancel anytime in Settings")
                    .font(.system(size: 11))
                    .foregroundStyle(theme.ink3)
            }
            .padding(.bottom, 28)
            .background(theme.bg)
        }
    }

    // MARK: - Helpers

    private var selectedProduct: Product? {
        store.products.first { $0.id == selectedProductID }
    }

    private var ctaLabel: String {
        if let product = selectedProduct {
            if product.id == StoreService.lifetimeID {
                return "Buy Lifetime — \(product.displayPrice)"
            }
            return "Subscribe — \(product.displayPrice)"
        }
        switch selectedProductID {
        case StoreService.yearlyID:   return "Subscribe — $19.99 / year"
        case StoreService.monthlyID:  return "Subscribe — $2.99 / month"
        case StoreService.lifetimeID: return "Buy Lifetime — $39.99"
        default: return "Subscribe"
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
}

// MARK: - Plan Card V2

private struct PlanCardV2: View {
    let id: String
    let title: String
    let subtitle: String
    let price: String
    let badge: String?
    let isSelected: Bool
    let theme: AppTheme
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                // Radio dot
                ZStack {
                    Circle()
                        .strokeBorder(
                            isSelected ? theme.accent : theme.ink3,
                            lineWidth: isSelected ? 2 : 1.5
                        )
                        .frame(width: 22, height: 22)
                    if isSelected {
                        Circle()
                            .fill(theme.accent)
                            .frame(width: 12, height: 12)
                    }
                }
                .animation(.spring(duration: 0.18), value: isSelected)

                // Labels
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(theme.ink)
                        if let badge {
                            Text(badge)
                                .font(.system(size: 9, weight: .bold))
                                .tracking(0.8)
                                .foregroundStyle(theme.accent)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(theme.accent.opacity(0.12), in: Capsule())
                        }
                    }
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(theme.ink3)
                }

                Spacer()

                // Price
                Text(price)
                    .font(.system(size: 17, weight: .bold))
                    .tracking(-0.3)
                    .foregroundStyle(theme.ink)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(
                        isSelected ? theme.accent : theme.divider,
                        lineWidth: isSelected ? 1.5 : 0.5
                    )
            )
            .shadow(
                color: isSelected ? theme.accent.opacity(0.15) : .clear,
                radius: 8, y: 3
            )
            .animation(.spring(duration: 0.18), value: isSelected)
        }
        .buttonStyle(.plain)
    }
}
