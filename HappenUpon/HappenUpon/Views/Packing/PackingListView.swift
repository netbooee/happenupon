import SwiftUI
import SwiftData

/// Entry point for a trip's packing list.
/// Lazily creates a PackingList if the trip doesn't have one, and routes to
/// either the wizard (first time) or the results screen (subsequent opens).
struct PackingListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Bindable var trip: Trip

    var body: some View {
        Group {
            if let list = trip.packingList {
                // Single source of truth: hasBeenGenerated.
                // Redo button flips it back to false → wizard re-appears.
                // Wizard's "Build my list" flips it to true → results appear.
                if list.hasBeenGenerated {
                    PackingResultsView(trip: trip, list: list)
                } else {
                    PackingWizardView(trip: trip, list: list)
                }
            } else {
                Color.clear.onAppear { ensureList() }
            }
        }
        .onAppear { ensureList() }
    }

    private func ensureList() {
        guard trip.packingList == nil else { return }
        let list = PackingList()
        list.trip = trip
        // Pre-fill days from the trip dates — user can override in the wizard
        list.days = min(30, max(1, trip.dayCount))
        modelContext.insert(list)
        trip.packingList = list
        try? modelContext.save()
    }
}

// MARK: - Wizard (4 steps)

struct PackingWizardView: View {
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Bindable var trip: Trip
    @Bindable var list: PackingList

    @State private var step: Int = 0
    private let totalSteps = 4

    private var canAdvance: Bool {
        switch step {
        case 0: return !list.gender.isEmpty
        case 2: return !list.climate.isEmpty
        default: return true
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            progress
            ScrollView { scrollContent.padding(.bottom, 20) }
            actionBar
        }
        .background(theme.bg.ignoresSafeArea())
    }

    // MARK: Header

    private var header: some View {
        HStack {
            Button(step == 0 ? "Cancel" : "Back") {
                if step == 0 { dismiss() } else { step -= 1 }
            }
            .font(.system(size: 17))
            .foregroundStyle(theme.accent)
            Spacer()
            Text("Packing List")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(theme.ink)
            Spacer()
            Text("\(step + 1) of \(totalSteps)")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(theme.ink3)
                .monospacedDigit()
        }
        .padding(.horizontal, 18)
        .padding(.top, 14)
        .padding(.bottom, 8)
    }

    private var progress: some View {
        HStack(spacing: 6) {
            ForEach(0..<totalSteps, id: \.self) { i in
                RoundedRectangle(cornerRadius: 2)
                    .fill(i <= step ? theme.accent : theme.divider)
                    .frame(height: 4)
                    .animation(.easeInOut(duration: 0.25), value: step)
            }
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 8)
    }

    // MARK: Scroll content

    private var scrollContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            prompt
            switch step {
            case 0: genderStep
            case 1: daysStep
            case 2: climateStep
            default: stylesStep
            }
        }
    }

    private var prompt: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(stepTitle)
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(theme.ink)
                .kerning(-0.6)
                .lineSpacing(2)
            Text(stepSub)
                .font(.system(size: 14))
                .foregroundStyle(theme.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 22)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }

    private var stepTitle: String {
        switch step {
        case 0: return "Who are you packing for?"
        case 1: return "How long is the trip?"
        case 2: return "What's the weather like?"
        default: return "Anything else?"
        }
    }
    private var stepSub: String {
        switch step {
        case 0: return "We tailor clothing and toiletries to suit."
        case 1: return "Quantities scale with the number of days."
        case 2: return "Sets the right layers, footwear and extras."
        default: return "Pick anything that applies — optional."
        }
    }

    // MARK: Step 0 — Gender

    private var genderStep: some View {
        VStack(spacing: 10) {
            PackChoiceRow(selected: list.gender == "men",
                          symbol: "person.fill",
                          tintBg: PackingTint.clothing.bgHex, tintFg: PackingTint.clothing.fgHex,
                          title: "A man", sub: "Men's clothing & grooming") {
                list.gender = "men"
            }
            PackChoiceRow(selected: list.gender == "women",
                          symbol: "person.fill",
                          tintBg: PackingTint.docs.bgHex, tintFg: PackingTint.docs.fgHex,
                          title: "A woman", sub: "Women's clothing & toiletries") {
                list.gender = "women"
            }
            PackChoiceRow(selected: list.gender == "child",
                          symbol: "figure.child",
                          tintBg: PackingTint.weather.bgHex, tintFg: PackingTint.weather.fgHex,
                          title: "A child", sub: "Kid-sized basics, spares & comforts") {
                list.gender = "child"
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }

    // MARK: Step 1 — Days

    private var daysStep: some View {
        VStack(spacing: 14) {
            // Stepper card
            HStack(spacing: 28) {
                Button { list.days = max(1, list.days - 1) } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(theme.ink)
                        .frame(width: 46, height: 46)
                        .background(theme.surfaceAlt, in: Circle())
                        .overlay(Circle().stroke(theme.divider, lineWidth: 0.5))
                }
                VStack(spacing: 4) {
                    Text("\(list.days)")
                        .font(.system(size: 56, weight: .bold))
                        .kerning(-2)
                        .monospacedDigit()
                        .foregroundStyle(theme.ink)
                    Text(list.days == 1 ? "day" : "days")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(theme.ink3)
                }
                .frame(minWidth: 96)
                Button { list.days = min(30, list.days + 1) } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 46, height: 46)
                        .background(theme.accent, in: Circle())
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.black.opacity(0.04), lineWidth: 0.5))

            // Preset chips
            HStack(spacing: 8) {
                ForEach([(3, "Weekend"), (7, "A week"), (14, "Two weeks")], id: \.0) { preset in
                    let on = list.days == preset.0
                    Button { list.days = preset.0 } label: {
                        VStack(spacing: 1) {
                            Text("\(preset.0)")
                                .font(.system(size: 15, weight: .bold))
                                .kerning(-0.2)
                                .foregroundStyle(on ? theme.accent : theme.ink)
                            Text(preset.1)
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(on ? theme.accent : theme.ink3)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(on ? theme.accentSoft : theme.surface,
                                    in: RoundedRectangle(cornerRadius: 13))
                        .overlay(RoundedRectangle(cornerRadius: 13)
                            .stroke(on ? theme.accent : Color.black.opacity(0.04),
                                    lineWidth: on ? 1.5 : 0.5))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 20)
    }

    // MARK: Step 2 — Climate

    private var climateStep: some View {
        VStack(spacing: 10) {
            ForEach(PackingClimate.allCases) { c in
                PackChoiceRow(selected: list.climate == c.id,
                              symbol: c.symbol,
                              tintBg: PackingTint.weather.bgHex, tintFg: PackingTint.weather.fgHex,
                              title: c.label, sub: c.sub) {
                    list.climate = c.id
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }

    // MARK: Step 3 — Styles + toggles

    private var stylesStep: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Wrap of multi-select chips
            FlowLayout(spacing: 9) {
                ForEach(PackingStyle.allCases) { s in
                    let active = list.tags.contains(s.id)
                    Button { toggleTag(s.id) } label: {
                        HStack(spacing: 8) {
                            Image(systemName: s.symbol)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(active ? .white : theme.ink2)
                            Text(s.label)
                                .font(.system(size: 14, weight: .medium))
                                .kerning(-0.1)
                                .foregroundStyle(active ? .white : theme.ink)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(active ? theme.accent : theme.surface,
                                    in: Capsule())
                        .overlay(Capsule().stroke(active ? theme.accent : theme.divider,
                                                  lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)

            // Eyebrow
            Text("PACKING PREFERENCES")
                .font(.system(size: 12, weight: .bold))
                .kerning(0.96)
                .foregroundStyle(theme.ink2)
                .padding(.horizontal, 22)
                .padding(.top, 24)
                .padding(.bottom, 8)

            // Toggle card
            VStack(spacing: 0) {
                togglesRow("Laundry available", isOn: Binding(
                    get: { list.tags.contains("laundry") },
                    set: { _ in toggleTag("laundry") }
                ))
            }
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.black.opacity(0.04), lineWidth: 0.5))
            .padding(.horizontal, 16)

            Text("On trips over 5 days, reduces clothing quantities by ~40% — so you pack for half the trip, not all of it.")
                .font(.system(size: 12.5))
                .foregroundStyle(theme.ink3)
                .padding(.horizontal, 22)
                .padding(.top, 10)
        }
    }

    private func togglesRow(_ label: String, isOn: Binding<Bool>) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 15.5, weight: .medium))
                .foregroundStyle(theme.ink)
            Spacer()
            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(theme.accent)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
    }

    private func toggleTag(_ id: String) {
        var updated = list.tags
        if let idx = updated.firstIndex(of: id) { updated.remove(at: idx) }
        else { updated.append(id) }
        list.tags = updated
    }

    // MARK: Bottom action bar

    private var actionBar: some View {
        VStack {
            Divider().background(theme.divider)
            Button(action: advance) {
                HStack(spacing: 8) {
                    if step == totalSteps - 1 {
                        Image(systemName: "sparkles")
                            .font(.system(size: 17))
                        Text("Build my list")
                    } else {
                        Text("Continue")
                    }
                }
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(canAdvance ? .white : theme.ink3)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(canAdvance ? theme.accent : theme.surfaceAlt,
                            in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
            .disabled(!canAdvance)
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
        .background(theme.bg)
    }

    private func advance() {
        if step < totalSteps - 1 {
            step += 1
        } else {
            list.hasBeenGenerated = true
            try? modelContext.save()
        }
    }
}

// MARK: - Reusable choice row

private struct PackChoiceRow: View {
    @Environment(\.theme) private var theme
    let selected: Bool
    let symbol: String
    let tintBg: String
    let tintFg: String
    let title: String
    let sub: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(Color(hex: tintFg))
                    .frame(width: 46, height: 46)
                    .background(Color(hex: tintBg), in: RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .kerning(-0.2)
                        .foregroundStyle(theme.ink)
                    Text(sub)
                        .font(.system(size: 12.5))
                        .foregroundStyle(theme.ink3)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                ZStack {
                    Circle()
                        .strokeBorder(selected ? theme.accent : theme.divider, lineWidth: 2)
                        .background(Circle().fill(selected ? theme.accent : Color.clear))
                        .frame(width: 24, height: 24)
                    if selected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .heavy))
                            .foregroundStyle(.white)
                    }
                }
            }
            .padding(14)
            .background(selected ? theme.accentSoft : theme.surface,
                        in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16)
                .stroke(selected ? theme.accent : Color.clear, lineWidth: 1.5))
            .overlay(RoundedRectangle(cornerRadius: 16)
                .stroke(selected ? Color.clear : Color.black.opacity(0.04), lineWidth: 0.5))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Flow layout for chip wrapping

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        return arrange(subviews: subviews, width: width).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let arr = arrange(subviews: subviews, width: bounds.width)
        for (idx, point) in arr.points.enumerated() {
            subviews[idx].place(at: CGPoint(x: bounds.minX + point.x, y: bounds.minY + point.y),
                                proposal: ProposedViewSize(arr.sizes[idx]))
        }
    }

    private func arrange(subviews: Subviews, width: CGFloat) -> (points: [CGPoint], sizes: [CGSize], size: CGSize) {
        var points: [CGPoint] = []
        var sizes: [CGSize] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var totalHeight: CGFloat = 0
        for sub in subviews {
            let size = sub.sizeThatFits(.unspecified)
            if x + size.width > width && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            points.append(CGPoint(x: x, y: y))
            sizes.append(size)
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            totalHeight = max(totalHeight, y + rowHeight)
        }
        return (points, sizes, CGSize(width: width, height: totalHeight))
    }
}
