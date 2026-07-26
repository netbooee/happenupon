import SwiftUI
import SwiftData
import UIKit

/// Displays the generated packing list with progress, gender switcher,
/// categorized items, skip/undo, and inline add-item per category.
struct PackingResultsView: View {
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Bindable var trip: Trip
    @Bindable var list: PackingList

    @State private var addingCatKey: String? = nil
    @State private var draftItemName: String = ""
    @State private var showingShareSheet: Bool = false

    // MARK: Derived data

    private var categories: [PackingCategory] {
        let base = PackingGenerator.generate(gender: list.gender,
                                             days: list.days,
                                             climate: list.climate,
                                             tags: list.tags)
        // Merge custom items per category
        return base.map { cat in
            let customs = list.customItems(gender: list.gender, catKey: cat.key)
                .map { PackingItem(name: $0.name, qty: $0.qty, isCustom: true) }
            return PackingCategory(id: cat.id, label: cat.label, symbol: cat.symbol,
                                   items: cat.items + customs)
        }
    }

    private func id(_ catKey: String, _ name: String) -> String {
        PackingGenerator.id(gender: list.gender, catKey: catKey, name: name)
    }

    private func activeItems(in cat: PackingCategory) -> [PackingItem] {
        cat.items.filter { !list.isSkipped(id(cat.key, $0.name)) }
    }

    private var totalActive: Int { categories.reduce(0) { $0 + activeItems(in: $1).count } }
    private var totalDone: Int {
        categories.reduce(0) { sum, cat in
            sum + activeItems(in: cat).filter { list.isPacked(id(cat.key, $0.name)) }.count
        }
    }
    private var totalSkipped: Int {
        categories.reduce(0) { sum, cat in
            sum + cat.items.filter { list.isSkipped(id(cat.key, $0.name)) }.count
        }
    }
    private var progressPct: Double {
        totalActive > 0 ? Double(totalDone) / Double(totalActive) : 0
    }
    private var climateLabel: String {
        PackingClimate(rawValue: list.climate)?.label ?? list.climate
    }

    // MARK: Body

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(spacing: 0) {
                    summaryCard.padding(.horizontal, 16).padding(.top, 4)
                    ForEach(categories) { cat in
                        categorySection(cat)
                    }
                    shareFooter
                }
                .padding(.bottom, 40)
            }
        }
        .background(theme.bg.ignoresSafeArea())
        .sheet(isPresented: $showingShareSheet) {
            ShareSheet(activityItems: [shareText])
                .presentationDetents([.medium, .large])
        }
    }

    // MARK: Header

    private var header: some View {
        HStack {
            Button("Done") { dismiss() }
                .font(.system(size: 17))
                .foregroundStyle(theme.accent)
            Spacer()
            Text("Packing List")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(theme.ink)
            Spacer()
            Button("Redo") {
                list.hasBeenGenerated = false
                try? modelContext.save()
            }
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(theme.accent)
        }
        .padding(.horizontal, 18)
        .padding(.top, 14)
        .padding(.bottom, 8)
    }

    // MARK: Summary card

    private var summaryCard: some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "checklist")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(theme.accent)
                    .frame(width: 46, height: 46)
                    .background(theme.accentSoft, in: RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(totalActive) items to pack")
                        .font(.system(size: 18, weight: .bold))
                        .kerning(-0.3)
                        .foregroundStyle(theme.ink)
                    Text(totalSkipped > 0
                         ? "\(list.days) days · \(climateLabel) · \(totalSkipped) skipped"
                         : "\(list.days) days · \(climateLabel)")
                        .font(.system(size: 13))
                        .foregroundStyle(theme.ink2)
                }
                Spacer(minLength: 0)
            }

            // Progress bar + count
            HStack(spacing: 10) {
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(theme.surfaceAlt)
                        .frame(height: 8)
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(theme.divider, lineWidth: 0.5))
                    GeometryReader { geo in
                        RoundedRectangle(cornerRadius: 4)
                            .fill(theme.accent)
                            .frame(width: geo.size.width * progressPct, height: 8)
                            .animation(.easeOut(duration: 0.3), value: progressPct)
                    }
                    .frame(height: 8)
                }
                Text("\(totalDone)/\(totalActive)")
                    .font(.system(size: 13, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(theme.ink2)
            }

            // Gender segmented control
            HStack(spacing: 4) {
                ForEach([("men", "Men's"), ("women", "Women's"), ("child", "Child's")], id: \.0) { id, label in
                    let on = list.gender == id
                    Button { list.gender = id } label: {
                        Text(label)
                            .font(.system(size: 14, weight: .semibold))
                            .kerning(-0.1)
                            .foregroundStyle(on ? theme.ink : theme.ink2)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(on ? theme.surface : Color.clear,
                                        in: RoundedRectangle(cornerRadius: 9))
                            .shadow(color: on ? .black.opacity(0.06) : .clear, radius: 1, y: 1)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(theme.surfaceAlt, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.divider, lineWidth: 0.5))
        }
        .padding(16)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.black.opacity(0.04), lineWidth: 0.5))
    }

    // MARK: Category section

    @ViewBuilder
    private func categorySection(_ cat: PackingCategory) -> some View {
        let tint = PackingTint.forKey(cat.key)
        let active = activeItems(in: cat)
        let catDone = active.filter { list.isPacked(id(cat.key, $0.name)) }.count

        VStack(spacing: 0) {
            // Header
            HStack(spacing: 10) {
                Image(systemName: cat.symbol)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color(hex: tint.fgHex))
                    .frame(width: 26, height: 26)
                    .background(Color(hex: tint.bgHex), in: RoundedRectangle(cornerRadius: 8))
                Text(cat.label.uppercased())
                    .font(.system(size: 12, weight: .bold))
                    .kerning(0.96)
                    .foregroundStyle(theme.ink2)
                Spacer()
                Text("\(catDone)/\(active.count)")
                    .font(.system(size: 12, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(theme.ink3)
            }
            .padding(.horizontal, 22)
            .padding(.top, 20)
            .padding(.bottom, 8)

            // Card of rows
            VStack(spacing: 0) {
                ForEach(Array(cat.items.enumerated()), id: \.element.name) { idx, item in
                    PackingItemRow(item: item,
                                   packed: list.isPacked(id(cat.key, item.name)),
                                   skipped: list.isSkipped(id(cat.key, item.name)),
                                   onToggle: { list.togglePacked(id(cat.key, item.name)); save() },
                                   onSkip:   { list.toggleSkipped(id(cat.key, item.name)); save() },
                                   isLast: idx == cat.items.count - 1 && addingCatKey != cat.key)
                }

                // Add-item composer or trigger
                if addingCatKey == cat.key {
                    addComposer(catKey: cat.key, catLabel: cat.label)
                } else {
                    addTriggerRow(catKey: cat.key)
                }
            }
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.black.opacity(0.04), lineWidth: 0.5))
            .padding(.horizontal, 16)
        }
    }

    private func addTriggerRow(catKey: String) -> some View {
        Button {
            addingCatKey = catKey
            draftItemName = ""
        } label: {
            HStack(spacing: 12) {
                Circle()
                    .strokeBorder(theme.ink3, style: StrokeStyle(lineWidth: 1.5, dash: [3, 2]))
                    .frame(width: 24, height: 24)
                    .overlay(Image(systemName: "plus")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(theme.ink3))
                Text("Add item")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(theme.accent)
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
    }

    private func addComposer(catKey: String, catLabel: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "plus")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(theme.accent)
            TextField("Add to \(catLabel.lowercased())…", text: $draftItemName)
                .font(.system(size: 15.5))
                .foregroundStyle(theme.ink)
                .submitLabel(.done)
                .onSubmit { commitAdd(catKey: catKey) }
            if !draftItemName.trimmingCharacters(in: .whitespaces).isEmpty {
                Button("Add") { commitAdd(catKey: catKey) }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14).padding(.vertical, 6)
                    .background(theme.accent, in: Capsule())
            } else {
                Button("Done") { addingCatKey = nil; draftItemName = "" }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(theme.ink3)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(theme.surfaceAlt)
    }

    private func commitAdd(catKey: String) {
        let name = draftItemName.trimmingCharacters(in: .whitespaces)
        if !name.isEmpty {
            list.addCustomItem(name, gender: list.gender, catKey: catKey)
            save()
        }
        draftItemName = ""
        // Stay in composer mode to allow rapid entry; user taps Done to close
    }

    // MARK: Share footer

    private var shareFooter: some View {
        Button { showingShareSheet = true } label: {
            HStack(spacing: 8) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 16, weight: .medium))
                Text("Share checklist")
                    .font(.system(size: 16, weight: .semibold))
            }
            .foregroundStyle(theme.accent)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.black.opacity(0.04), lineWidth: 0.5))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.top, 24)
    }

    private var shareText: String {
        var out = "\(trip.emoji) \(trip.name) — Packing List\n"
        out += "\(list.days) days · \(climateLabel)\n\n"
        for cat in categories {
            let active = activeItems(in: cat)
            if active.isEmpty { continue }
            out += "\(cat.label.uppercased())\n"
            for item in active {
                let packed = list.isPacked(id(cat.key, item.name))
                let prefix = packed ? "✓" : "○"
                let qty = item.qty > 1 ? " ×\(item.qty)" : ""
                out += "  \(prefix) \(item.name)\(qty)\n"
            }
            out += "\n"
        }
        return out
    }

    private func save() {
        try? modelContext.save()
    }
}

// MARK: - Item row

private struct PackingItemRow: View {
    @Environment(\.theme) private var theme
    let item: PackingItem
    let packed: Bool
    let skipped: Bool
    let onToggle: () -> Void
    let onSkip: () -> Void
    let isLast: Bool

    var body: some View {
        Group {
            if skipped {
                skippedRow
            } else {
                normalRow
            }
        }
        .overlay(alignment: .bottom) {
            if !isLast {
                Rectangle()
                    .fill(theme.divider)
                    .frame(height: 0.5)
                    .padding(.leading, 14)
            }
        }
    }

    private var normalRow: some View {
        HStack(spacing: 12) {
            // Checkbox
            Button(action: onToggle) {
                ZStack {
                    Circle()
                        .strokeBorder(packed ? theme.accent : theme.divider, lineWidth: 2)
                        .background(Circle().fill(packed ? theme.accent : Color.clear))
                        .frame(width: 24, height: 24)
                    if packed {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .heavy))
                            .foregroundStyle(.white)
                    }
                }
            }
            .buttonStyle(.plain)

            // Name + custom badge
            Button(action: onToggle) {
                HStack(spacing: 7) {
                    Text(item.name)
                        .font(.system(size: 15.5))
                        .kerning(-0.1)
                        .strikethrough(packed, color: theme.ink3)
                        .foregroundStyle(packed ? theme.ink3 : theme.ink)
                        .multilineTextAlignment(.leading)
                    if item.isCustom {
                        Text("ADDED")
                            .font(.system(size: 10, weight: .bold))
                            .kerning(0.6)
                            .foregroundStyle(theme.accent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1)
                            .background(theme.accentSoft, in: Capsule())
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            // Quantity pill
            if item.qty > 1 {
                Text("×\(item.qty)")
                    .font(.system(size: 13, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(packed ? theme.ink3 : theme.ink2)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(packed ? Color.clear : theme.surfaceAlt, in: Capsule())
                    .overlay(Capsule().stroke(packed ? Color.clear : theme.divider, lineWidth: 0.5))
            }

            // Skip button
            Button(action: onSkip) {
                Image(systemName: "nosign")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(theme.ink3)
                    .frame(width: 30, height: 30)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private var skippedRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "nosign")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(theme.ink3)
                .frame(width: 24, height: 24)
            Text(item.name)
                .font(.system(size: 15.5))
                .strikethrough(true, color: theme.ink3)
                .foregroundStyle(theme.ink3)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("SKIPPED")
                .font(.system(size: 11, weight: .bold))
                .kerning(0.66)
                .foregroundStyle(theme.ink3)
            Button("Undo", action: onSkip)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(theme.accent)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(theme.surfaceAlt)
    }
}

// MARK: - UIActivityViewController wrapper

private struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
