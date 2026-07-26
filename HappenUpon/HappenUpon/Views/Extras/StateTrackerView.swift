import SwiftUI

// MARK: - Hex shape

private struct HexShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        p.move(to:    CGPoint(x: 0.25 * w, y: 0))
        p.addLine(to: CGPoint(x: 0.75 * w, y: 0))
        p.addLine(to: CGPoint(x: w,         y: 0.5 * h))
        p.addLine(to: CGPoint(x: 0.75 * w, y: h))
        p.addLine(to: CGPoint(x: 0.25 * w, y: h))
        p.addLine(to: CGPoint(x: 0,         y: 0.5 * h))
        p.closeSubpath()
        return p
    }
}

// MARK: - State data

private struct USState {
    let abbr: String
    let name: String
    let row:  Int
    let col:  Int
}

private let usStates: [USState] = [
    USState(abbr: "ME", name: "Maine",          row: 0, col: 11),
    USState(abbr: "VT", name: "Vermont",        row: 1, col: 10),
    USState(abbr: "NH", name: "New Hampshire",  row: 1, col: 11),
    USState(abbr: "WA", name: "Washington",     row: 2, col: 1),
    USState(abbr: "ID", name: "Idaho",          row: 2, col: 2),
    USState(abbr: "MT", name: "Montana",        row: 2, col: 3),
    USState(abbr: "ND", name: "North Dakota",   row: 2, col: 4),
    USState(abbr: "MN", name: "Minnesota",      row: 2, col: 5),
    USState(abbr: "WI", name: "Wisconsin",      row: 2, col: 6),
    USState(abbr: "MI", name: "Michigan",       row: 2, col: 8),
    USState(abbr: "NY", name: "New York",       row: 2, col: 9),
    USState(abbr: "MA", name: "Massachusetts",  row: 2, col: 10),
    USState(abbr: "RI", name: "Rhode Island",   row: 2, col: 11),
    USState(abbr: "OR", name: "Oregon",         row: 3, col: 1),
    USState(abbr: "NV", name: "Nevada",         row: 3, col: 2),
    USState(abbr: "WY", name: "Wyoming",        row: 3, col: 3),
    USState(abbr: "SD", name: "South Dakota",   row: 3, col: 4),
    USState(abbr: "IA", name: "Iowa",           row: 3, col: 5),
    USState(abbr: "IL", name: "Illinois",       row: 3, col: 6),
    USState(abbr: "IN", name: "Indiana",        row: 3, col: 7),
    USState(abbr: "OH", name: "Ohio",           row: 3, col: 8),
    USState(abbr: "PA", name: "Pennsylvania",   row: 3, col: 9),
    USState(abbr: "NJ", name: "New Jersey",     row: 3, col: 10),
    USState(abbr: "CT", name: "Connecticut",    row: 3, col: 11),
    USState(abbr: "CA", name: "California",     row: 4, col: 1),
    USState(abbr: "UT", name: "Utah",           row: 4, col: 2),
    USState(abbr: "CO", name: "Colorado",       row: 4, col: 3),
    USState(abbr: "NE", name: "Nebraska",       row: 4, col: 4),
    USState(abbr: "MO", name: "Missouri",       row: 4, col: 5),
    USState(abbr: "KY", name: "Kentucky",       row: 4, col: 6),
    USState(abbr: "WV", name: "West Virginia",  row: 4, col: 7),
    USState(abbr: "VA", name: "Virginia",       row: 4, col: 8),
    USState(abbr: "MD", name: "Maryland",       row: 4, col: 9),
    USState(abbr: "DE", name: "Delaware",       row: 4, col: 10),
    USState(abbr: "AZ", name: "Arizona",        row: 5, col: 2),
    USState(abbr: "NM", name: "New Mexico",     row: 5, col: 3),
    USState(abbr: "KS", name: "Kansas",         row: 5, col: 4),
    USState(abbr: "AR", name: "Arkansas",       row: 5, col: 5),
    USState(abbr: "TN", name: "Tennessee",      row: 5, col: 6),
    USState(abbr: "NC", name: "North Carolina", row: 5, col: 7),
    USState(abbr: "SC", name: "South Carolina", row: 5, col: 8),
    USState(abbr: "OK", name: "Oklahoma",       row: 6, col: 4),
    USState(abbr: "LA", name: "Louisiana",      row: 6, col: 5),
    USState(abbr: "MS", name: "Mississippi",    row: 6, col: 6),
    USState(abbr: "AL", name: "Alabama",        row: 6, col: 7),
    USState(abbr: "GA", name: "Georgia",        row: 6, col: 8),
    USState(abbr: "HI", name: "Hawaii",         row: 7, col: 0),
    USState(abbr: "AK", name: "Alaska",         row: 7, col: 1),
    USState(abbr: "TX", name: "Texas",          row: 7, col: 4),
    USState(abbr: "FL", name: "Florida",        row: 7, col: 9),
]

// MARK: - Hex geometry constants

private let hexW:    CGFloat = 40
private let hexH:    CGFloat = 36
private let colStep: CGFloat = 32
private let rowStep: CGFloat = 34

// AK and HI are nudged upward so they sit closer to the continental US.
private let akHiYNudge: CGFloat = 14

private func hexCenter(for state: USState) -> CGPoint {
    let x = CGFloat(state.col) * colStep + hexW / 2
    var y = CGFloat(state.row) * rowStep
        + (state.col % 2 == 1 ? rowStep / 2 : 0)
        + hexH / 2
    if state.abbr == "HI" || state.abbr == "AK" { y -= akHiYNudge }
    return CGPoint(x: x, y: y)
}

private var boardW: CGFloat { 12 * colStep + hexW }
private var boardH: CGFloat {
    // Tallest point is FL (row 7, odd col) without nudge
    let maxY = CGFloat(7) * rowStep + rowStep / 2 + hexH
    return maxY + 4
}

// MARK: - Share card (rendered off-screen for export)

private struct StateShareCard: View {
    let visited: Set<String>
    let accentColor: Color

    private var count: Int { visited.count }
    private var pct: Double { Double(count) / 50.0 }

    var body: some View {
        VStack(spacing: 0) {
            // KPI header
            VStack(spacing: 10) {
                Text("HappenUpon · State Tracker")
                    .font(.system(size: 12, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(Color.gray.opacity(0.6))

                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text("\(count)")
                        .font(.system(size: 56, weight: .black).monospacedDigit())
                        .kerning(-2)
                        .foregroundStyle(accentColor)
                    Text("/ 50 states visited")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color(white: 0.4))
                        .offset(y: -4)
                }

                ZStack(alignment: .leading) {
                    Capsule().fill(Color(white: 0.92))
                    Capsule()
                        .fill(accentColor)
                        .frame(width: max(0, 280 * pct))
                }
                .frame(width: 280, height: 8)

                Text("\(Int(pct * 100))% of the US explored")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color(white: 0.5))
            }
            .padding(.top, 28)
            .padding(.bottom, 20)
            .padding(.horizontal, 24)

            Divider().opacity(0.15)

            // Non-interactive hex map
            ZStack {
                Color.clear.frame(width: boardW, height: boardH)
                ForEach(usStates, id: \.abbr) { state in
                    let on = visited.contains(state.abbr)
                    let c  = hexCenter(for: state)
                    ZStack {
                        HexShape().fill(on ? accentColor : Color(white: 0.91))
                        Text(state.abbr)
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(on ? .white : Color(white: 0.55))
                    }
                    .frame(width: hexW, height: hexH)
                    .position(c)
                }
            }
            .frame(width: boardW, height: boardH)
            .padding(.vertical, 16)
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }
}

// MARK: - Main view

struct StateTrackerView: View {
    @Environment(\.theme) private var theme

    @AppStorage("visitedStateAbbrs") private var visitedJSON: String = "[]"
    @State private var lastTapped: String? = nil

    // MARK: - Visited state

    private var visited: Set<String> {
        guard let data = visitedJSON.data(using: .utf8),
              let arr  = try? JSONDecoder().decode([String].self, from: data)
        else { return [] }
        return Set(arr)
    }

    private func toggle(_ abbr: String) {
        var v = visited
        if v.contains(abbr) { v.remove(abbr) } else { v.insert(abbr) }
        visitedJSON = (try? String(data: JSONEncoder().encode(Array(v)), encoding: .utf8)) ?? "[]"
        withAnimation(.spring(duration: 0.3)) { lastTapped = abbr }
    }

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                summaryCard
                    .padding(.horizontal, 16)
                    .padding(.top, 12)

                Text("Some states you plan. Some you happen upon.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(theme.ink3)
                    .padding(.horizontal, 22)
                    .padding(.top, 10)
                    .padding(.bottom, 4)

                hexMap

                legendRow
                    .padding(.horizontal, 22)
                    .padding(.top, 6)

                stateList
                    .padding(.top, 20)
                    .padding(.bottom, 32)
            }
        }
        .background(theme.bg.ignoresSafeArea())
        .navigationTitle("State Tracker")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { shareMap() } label: {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundStyle(theme.accent)
                }
            }
        }
    }

    // MARK: - Summary card

    private var summaryCard: some View {
        let count = visited.count
        let pct   = Double(count) / 50.0

        return VStack(spacing: 12) {
            HStack(alignment: .lastTextBaseline, spacing: 8) {
                Text("\(count)")
                    .font(.system(size: 44, weight: .bold).monospacedDigit())
                    .foregroundStyle(theme.ink)
                    .kerning(-1.5)
                Text("/ 50 states")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(theme.ink3)
                Spacer()
                Text("\(Int(pct * 100))%")
                    .font(.system(size: 15, weight: .semibold).monospacedDigit())
                    .foregroundStyle(theme.ink2)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(theme.surfaceAlt)
                        .overlay(Capsule().stroke(theme.divider, lineWidth: 0.5))
                    Capsule()
                        .fill(theme.accent)
                        .frame(width: max(0, geo.size.width * pct))
                }
            }
            .frame(height: 8)
            .animation(.spring(duration: 0.4), value: count)
        }
        .padding(16)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.black.opacity(0.04), lineWidth: 0.5))
    }

    // MARK: - Hex map

    private var hexMap: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            ZStack {
                Color.clear.frame(width: boardW, height: boardH)
                ForEach(usStates, id: \.abbr) { state in
                    hexCell(state).position(hexCenter(for: state))
                }
            }
            .frame(width: boardW, height: boardH)
            .padding(.horizontal, 12)
        }
    }

    private func hexCell(_ state: USState) -> some View {
        let isVisited = visited.contains(state.abbr)
        let isRecent  = lastTapped == state.abbr
        return Button {
            toggle(state.abbr)
        } label: {
            ZStack {
                HexShape()
                    .fill(isVisited ? theme.accent : theme.surfaceAlt)
                    .animation(.easeInOut(duration: 0.15), value: isVisited)
                    .overlay(
                        HexShape()
                            .stroke(isRecent ? theme.accent.opacity(0.6) : Color.clear, lineWidth: 2)
                            .scaleEffect(1.15)
                    )
                Text(state.abbr)
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(isVisited ? .white : theme.ink3)
            }
            .frame(width: hexW, height: hexH)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Legend + reset

    private var legendRow: some View {
        HStack(spacing: 16) {
            legendItem(color: theme.accent,     label: "Visited")
            legendItem(color: theme.surfaceAlt, label: "Not yet")
            Spacer()
            if !visited.isEmpty {
                Button("Reset") {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        visitedJSON = "[]"
                        lastTapped = nil
                    }
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(theme.ink3)
            }
        }
    }

    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: 6) {
            HexShape().fill(color).frame(width: 14, height: 12)
            Text(label)
                .font(.system(size: 12.5))
                .foregroundStyle(theme.ink2)
        }
    }

    // MARK: - State list

    private var stateList: some View {
        let sorted = usStates.sorted { $0.name < $1.name }
        let cols   = [GridItem(.flexible()), GridItem(.flexible())]

        return VStack(alignment: .leading, spacing: 0) {
            // Section header
            HStack {
                Text("ALL STATES")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(theme.ink3)
                Spacer()
                Text("\(visited.count) of 50 visited")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(theme.ink3)
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 10)

            LazyVGrid(columns: cols, spacing: 0) {
                ForEach(sorted, id: \.abbr) { state in
                    stateListRow(state)
                }
            }
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.black.opacity(0.04), lineWidth: 0.5))
            .padding(.horizontal, 16)
        }
    }

    private func stateListRow(_ state: USState) -> some View {
        let isVisited = visited.contains(state.abbr)
        let isRecent  = lastTapped == state.abbr

        return Button { toggle(state.abbr) } label: {
            HStack(spacing: 10) {
                Image(systemName: isVisited ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 18))
                    .foregroundStyle(isVisited ? theme.accent : theme.divider)
                    .animation(.spring(duration: 0.25), value: isVisited)

                VStack(alignment: .leading, spacing: 1) {
                    Text(state.name)
                        .font(.system(size: 13, weight: isRecent ? .semibold : .regular))
                        .foregroundStyle(isVisited ? theme.ink : theme.ink2)
                        .lineLimit(1)
                    Text(state.abbr)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(isVisited ? theme.accent : theme.ink3)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(isRecent ? theme.accentSoft.opacity(0.5) : Color.clear)
            .animation(.easeInOut(duration: 0.2), value: isRecent)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Share

    @MainActor
    private func shareMap() {
        let card = StateShareCard(visited: visited, accentColor: theme.accent)
            .frame(width: boardW + 48)

        let renderer = ImageRenderer(content: card)
        renderer.scale = 2.0
        guard let image = renderer.uiImage else { return }

        let count = visited.count
        let text  = "I've visited \(count) out of 50 US states! 🗺️ Tracked with HappenUpon."
        let activityVC = UIActivityViewController(
            activityItems: [image, text],
            applicationActivities: nil
        )

        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }),
              let rootVC = scene.keyWindow?.rootViewController
        else { return }

        var topVC = rootVC
        while let presented = topVC.presentedViewController { topVC = presented }

        if let popover = activityVC.popoverPresentationController {
            popover.sourceView = topVC.view
            popover.sourceRect = CGRect(x: topVC.view.bounds.midX,
                                        y: topVC.view.bounds.midY,
                                        width: 0, height: 0)
            popover.permittedArrowDirections = []
        }

        topVC.present(activityVC, animated: true)
    }
}
