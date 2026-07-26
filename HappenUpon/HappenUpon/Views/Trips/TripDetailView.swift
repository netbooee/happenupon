import CloudKit
import SwiftUI
import SwiftData

struct TripDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: StoreService

    let trip: Trip

    @State private var selectedDayIndex = 0
    @State private var showingAddItem = false
    @State private var showingExport = false
    @State private var showingEditTrip = false
    @State private var showingPaywall = false
    @State private var showingPackingList = false

    // Sharing
    @State private var shareError: String?
    @State private var isSyncing = false
    @State private var shareLink: URL?
    @State private var showingShareLink = false

    // Sync feedback
    @State private var showSyncSuccess = false
    @State private var syncFailed = false

    private var sortedDays: [TripDay] { trip.sortedDays }

    // MARK: - Sync helper

    /// Auto-syncs the trip to CloudKit and shows a toast on success or a
    /// retry banner on failure. All three sync trigger sites call this.
    private func syncIfShared() {
        guard trip.isSharedByMe else { return }
        syncFailed = false
        Task {
            await CloudKitSharingService.shared.syncToCloud(trip)
            if CloudKitSharingService.shared.errorMessage != nil {
                withAnimation(.spring(duration: 0.3)) { syncFailed = true }
            } else {
                withAnimation(.spring(duration: 0.3)) { showSyncSuccess = true }
                try? await Task.sleep(for: .seconds(2.5))
                withAnimation(.easeOut(duration: 0.3)) { showSyncSuccess = false }
            }
        }
    }

    /// True when this trip was shared WITH us (we are a recipient, not the owner).
    private var isSharedWithMe: Bool { !trip.isSharedByMe && trip.cloudKitRecordName != nil }

    private var selectedDay: TripDay? {
        guard selectedDayIndex < sortedDays.count else { return nil }
        return sortedDays[selectedDayIndex]
    }

    private var totalDays: Int {
        let d = Calendar.current.dateComponents([.day], from: trip.startDate, to: trip.endDate).day ?? 0
        return d + 1
    }

    private var dateRangeText: String {
        let fmt = DateIntervalFormatter()
        fmt.dateStyle = .medium; fmt.timeStyle = .none
        return fmt.string(from: trip.startDate, to: trip.endDate)
    }

    var body: some View {
        GeometryReader { proxy in
            let safeTop = proxy.safeAreaInsets.top
            // proxy.size.width can be 0 on the first layout pass — fall back to
            // UIScreen so the ZStack and content panel always have a real width.
            let screenW = proxy.size.width > 0
                ? proxy.size.width
                : UIScreen.main.bounds.width

            ZStack(alignment: .top) {
                theme.bg.ignoresSafeArea()

                // ── Hero strip ──────────────────────────────────────────
                heroStrip(safeTop: safeTop)
                    .frame(width: screenW)        // hard-pin to screen width
                    .frame(height: safeTop + 240)
                    .clipped()
                    .zIndex(0)

                // ── Content panel ───────────────────────────────────────
                contentPanel(availableWidth: screenW)
                    .frame(width: screenW)        // hard-pin — prevents ZStack centering drift
                    .padding(.top, safeTop + 224)
                    .zIndex(1)
            }
            .frame(width: screenW)
            .ignoresSafeArea()
        }
        // ── Floating add button — overlay on the full view so SwiftUI
        //    always has the correct frame without GeometryReader dependency.
        .overlay(alignment: .bottomTrailing) {
            fabButton
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showingAddItem) {
            if let day = selectedDay { AddItemSheet(day: day, trip: trip) }
        }
        .sheet(isPresented: $showingExport) { ExportView(trip: trip) }
        .sheet(isPresented: $showingEditTrip) {
            EditTripView(trip: trip, onDelete: {
                modelContext.delete(trip)
                dismiss()
            })
        }
        .sheet(isPresented: $showingPaywall) { PaywallView() }
        .sheet(isPresented: $showingPackingList) {
            PackingListView(trip: trip)
        }
        .alert("Share Error", isPresented: Binding(
            get: { shareError != nil },
            set: { if !$0 { shareError = nil } }
        )) {
            Button("OK", role: .cancel) { shareError = nil }
        } message: { Text(shareError ?? "") }
        .alert("Link Copied!", isPresented: $showingShareLink) {
            Button("OK", role: .cancel) { }
        } message: { Text(shareLink?.absoluteString ?? "Share link ready.") }
        .onAppear { jumpToCurrentDay() }
        // Sync success toast — slides up from above the FAB, auto-dismisses
        .overlay(alignment: .bottom) {
            if showSyncSuccess {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 13, weight: .semibold))
                    Text("Synced with collaborators")
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 11)
                .background(Color.green.mix(with: .black, by: 0.15), in: Capsule())
                .shadow(color: .black.opacity(0.18), radius: 12, x: 0, y: 4)
                .padding(.bottom, 120)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        // Owner: auto-sync to CloudKit whenever the add-item or edit-trip sheet closes
        .onChange(of: showingAddItem)  { _, isShowing in if !isShowing { syncIfShared() } }
        .onChange(of: showingEditTrip) { _, isShowing in if !isShowing { syncIfShared() } }
        // Recipient: auto-refresh when a CloudKit push arrives
        .onReceive(NotificationCenter.default.publisher(for: .cloudKitTripUpdated)) { _ in
            guard !trip.isSharedByMe, trip.cloudKitRecordName != nil else { return }
            Task { await CloudKitSharingService.shared.refreshSharedTrip(trip, into: modelContext) }
        }
    }

    // MARK: - Hero Strip

    @ViewBuilder
    private func heroStrip(safeTop: CGFloat) -> some View {
        ZStack(alignment: .bottom) {
            // Background photo / gradient
            TripHeroBackground(trip: trip, height: safeTop + 240)

            // Gradient overlay
            LinearGradient(
                stops: [
                    .init(color: .black.opacity(0.42), location: 0),
                    .init(color: .clear, location: 0.30),
                    .init(color: .clear, location: 0.50),
                    .init(color: .black.opacity(0.60), location: 1)
                ],
                startPoint: .top, endPoint: .bottom
            )

            // Nav row
            VStack {
                Spacer().frame(height: safeTop + 10)
                HStack(spacing: 8) {
                    NavigationBackButton()
                    Spacer()
                    heroActionButtons
                }
                .padding(.horizontal, 20)
                Spacer()
            }

            // Title block
            VStack(alignment: .leading, spacing: 3) {
                if !trip.destination.isEmpty {
                    Text(trip.destination.uppercased())
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1.1)
                        .foregroundStyle(.white.opacity(0.85))
                }
                HStack(spacing: 8) {
                    Text(trip.emoji).font(.system(size: 22))
                    Text(trip.name)
                        .font(.system(size: 28, weight: .bold))
                        .tracking(-0.5)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                Text("\(dateRangeText) · \(totalDays) day\(totalDays == 1 ? "" : "s")")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.85))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.bottom, 56)
        }
    }

    // MARK: - Hero Action Buttons

    @ViewBuilder
    private var heroActionButtons: some View {
        HStack(spacing: 8) {
            // Collaborate
            if trip.cloudKitRecordName != nil {
                Menu {
                    if trip.isSharedByMe {
                        Button { copyShareLink() } label: {
                            Label(isSyncing ? "Generating…" : "Copy Share Link", systemImage: "link")
                        }.disabled(isSyncing)
                        Button {
                            Task {
                                isSyncing = true
                                await CloudKitSharingService.shared.syncToCloud(trip)
                                isSyncing = false
                            }
                        } label: {
                            Label(isSyncing ? "Syncing…" : "Sync Changes", systemImage: "arrow.triangle.2.circlepath")
                        }.disabled(isSyncing)
                        Button(role: .destructive) {
                            trip.cloudKitRecordName = nil
                            trip.isSharedByMe = false
                        } label: {
                            Label("Reset Sharing", systemImage: "xmark.circle")
                        }
                    } else {
                        Button {
                            Task {
                                isSyncing = true
                                await CloudKitSharingService.shared.refreshSharedTrip(trip, into: modelContext)
                                isSyncing = false
                            }
                        } label: {
                            Label(isSyncing ? "Refreshing…" : "Refresh from Sharer", systemImage: "arrow.clockwise")
                        }.disabled(isSyncing)
                    }
                } label: {
                    GlassDarkButton(icon: "person.2.circle.fill", tint: .green)
                }
            } else {
                Menu {
                    Button {
                        guard store.isPro else { showingPaywall = true; return }
                        CloudSharingPresenter.present(trip: trip) { }
                    } label: {
                        Label("Share Trip", systemImage: "person.crop.circle.badge.plus")
                    }
                    // Informational — not a tappable action
                    Button { } label: {
                        Label("Recipient must have HappenUpon Pro", systemImage: "info.circle")
                    }
                    .disabled(true)
                } label: {
                    GlassDarkButton(icon: store.isPro ? "person.crop.circle.badge.plus" : "lock.fill")
                }
            }

            // Edit — hidden for recipients (read-only trips)
            if !isSharedWithMe {
                Button { showingEditTrip = true } label: {
                    GlassDarkButton(icon: "pencil")
                }
            }

            // Packing list — per-trip checklist with smart generator
            Button { showingPackingList = true } label: {
                GlassDarkButton(icon: "suitcase.fill")
            }

            // Export
            Button { showingExport = true } label: {
                GlassDarkButton(icon: "square.and.arrow.up")
            }
        }
    }

    // MARK: - Content Panel

    /// `availableWidth` comes from the outer GeometryReader — the ground-truth
    /// screen width — so row frames are always exact, regardless of how SwiftUI
    /// propagates (or fails to propagate) width constraints through ZStack layers.
    private func contentPanel(availableWidth: CGFloat) -> some View {
        VStack(spacing: 0) {
            if !sortedDays.isEmpty {
                dayPillScroller
                dayHeaderLine
            }

            // Read-only notice for recipients
            if isSharedWithMe {
                HStack(spacing: 6) {
                    Image(systemName: "eye.fill")
                        .font(.system(size: 11, weight: .semibold))
                    Text("View only · The organizer controls this itinerary")
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(theme.ink2)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(theme.ink2.opacity(0.07))
            }

            // Sync failure banner for owners — tapping retries
            if trip.isSharedByMe && syncFailed {
                Button {
                    syncFailed = false
                    syncIfShared()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 11, weight: .semibold))
                        Text("Couldn't sync · Tap to retry")
                            .font(.system(size: 12, weight: .medium))
                        Spacer()
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(Color.orange)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .background(Color.orange.opacity(0.12))
                }
                .buttonStyle(.plain)
                .transition(.move(edge: .top).combined(with: .opacity))
            }

            if let day = selectedDay {
                DayTimelineView(
                    day: day,
                    trip: trip,
                    availableWidth: availableWidth,
                    onAddTapped: { showingAddItem = true },
                    onItemChanged: { syncIfShared() }
                )
            } else if sortedDays.isEmpty {
                emptyTripView
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.bg)
        .clipShape(
            UnevenRoundedRectangle(cornerRadii:
                .init(topLeading: 24, bottomLeading: 0, bottomTrailing: 0, topTrailing: 24)
            )
        )
        .shadow(color: .black.opacity(0.06), radius: 24, x: 0, y: -8)
    }

    // MARK: - Day Pill Scroller

    private var dayPillScroller: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(sortedDays.enumerated()), id: \.offset) { index, day in
                        DayPillV2(
                            day: day,
                            dayNumber: index + 1,
                            isSelected: index == selectedDayIndex,
                            hasItems: !(day.items ?? []).isEmpty
                        )
                        .id(index)
                        .onTapGesture {
                            withAnimation(.spring(duration: 0.15)) {
                                selectedDayIndex = index
                            }
                            withAnimation(.easeInOut(duration: 0.2)) {
                                proxy.scrollTo(index, anchor: .center)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 10)
            }
        }
    }

    // MARK: - Day Header Line

    private var dayHeaderLine: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if let day = selectedDay,
               let index = sortedDays.firstIndex(where: { $0.id == day.id }) {
                let cal = Calendar.current
                let weekdayIdx = cal.component(.weekday, from: day.date) - 1
                let weekday = cal.weekdaySymbols[weekdayIdx]
                let dateStr = day.date.formatted(.dateTime.month(.abbreviated).day())
                let count = day.sortedItems.count

                Text("Day \(index + 1)  ·  \(weekday), \(dateStr)")
                    .font(.system(size: 17, weight: .semibold))
                    .tracking(-0.3)
                    .foregroundStyle(theme.ink)

                Spacer()

                Text("\(count) plan\(count == 1 ? "" : "s")")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(theme.ink3)
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 6)
    }

    // MARK: - Floating Add Button

    @ViewBuilder
    private var fabButton: some View {
        if !isSharedWithMe {
            Button { showingAddItem = true } label: {
                Image(systemName: "plus")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(theme.accent, in: Circle())
                    .shadow(color: .black.opacity(0.18), radius: 20, x: 0, y: 8)
            }
            .padding(.trailing, 22)
            .padding(.bottom, 22)
            // Sit above the tab bar — safeAreaPadding keeps it clear of the
            // home indicator on all devices automatically.
            .safeAreaPadding(.bottom, 66)
        }
    }

    // MARK: - Empty Trip View

    private var emptyTripView: some View {
        VStack(spacing: 16) {
            Text("No days yet.")
                .font(.headline)
                .foregroundStyle(theme.ink2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Helpers

    private func jumpToCurrentDay() {
        let today = Calendar.current.startOfDay(for: Date())
        if let index = sortedDays.firstIndex(where: {
            Calendar.current.startOfDay(for: $0.date) == today
        }) {
            selectedDayIndex = index
        }
    }

    private func copyShareLink() {
        Task {
            isSyncing = true
            do {
                let share = try await CloudKitSharingService.shared.shareTrip(trip)
                await MainActor.run {
                    trip.cloudKitRecordName = share.recordID.recordName
                    trip.isSharedByMe = true
                }
                let resolvedURL: URL?
                if let u = share.url {
                    resolvedURL = u
                } else {
                    let fetched = try await CloudKitSharingService.shared.fetchShare(recordID: share.recordID)
                    resolvedURL = fetched?.url
                }
                await MainActor.run {
                    isSyncing = false
                    if let url = resolvedURL {
                        UIPasteboard.general.string = url.absoluteString
                        shareLink = url
                        showingShareLink = true
                    } else {
                        shareError = "Share created but link not available yet — try again in a moment."
                    }
                }
            } catch {
                await MainActor.run {
                    isSyncing = false
                    shareError = error.localizedDescription
                }
            }
        }
    }
}

// MARK: - Glass Dark Button (hero nav overlay style)

private struct GlassDarkButton: View {
    let icon: String
    var tint: Color = .white

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: 36, height: 36)
            .background(.ultraThinMaterial, in: Circle())
    }
}

// MARK: - Navigation Back Button

private struct NavigationBackButton: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button { dismiss() } label: {
            Image(systemName: "chevron.left")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(.ultraThinMaterial, in: Circle())
        }
    }
}

// MARK: - Day Pill V2 (58 × 74pt)

struct DayPillV2: View {
    @Environment(\.theme) private var theme
    let day: TripDay
    let dayNumber: Int
    let isSelected: Bool
    let hasItems: Bool

    var body: some View {
        let cal = Calendar.current
        let weekday = cal.veryShortWeekdaySymbols[
            max(0, cal.component(.weekday, from: day.date) - 1)
        ].uppercased()
        let dayNum = cal.component(.day, from: day.date)
        let month = cal.shortMonthSymbols[
            max(0, cal.component(.month, from: day.date) - 1)
        ].prefix(3).uppercased()

        VStack(spacing: 1) {
            Text(weekday)
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.8)
                .opacity(isSelected ? 0.85 : 0.5)

            Text("\(dayNum)")
                .font(.system(size: 22, weight: .bold))
                .monospacedDigit()
                .tracking(-0.5)

            Text(month)
                .font(.system(size: 9.5, weight: .semibold))
                .tracking(0.8)
                .opacity(isSelected ? 0.7 : 0.4)

            if hasItems {
                RoundedRectangle(cornerRadius: 2)
                    .fill(isSelected ? Color.white.opacity(0.55) : theme.ink3)
                    .frame(width: 14, height: 4)
                    .opacity(isSelected ? 1 : 0.55)
                    .padding(.top, 2)
            } else {
                Color.clear.frame(height: 8) // keep pill height consistent
            }
        }
        .foregroundStyle(isSelected ? Color.white : theme.ink)
        .frame(width: 58, height: 74)
        .background(
            isSelected ? theme.accent : theme.surface,
            in: RoundedRectangle(cornerRadius: 16)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Color.black.opacity(isSelected ? 0 : 0.04), lineWidth: 0.5)
        )
        .shadow(
            color: isSelected ? .black.opacity(0.12) : .black.opacity(0.04),
            radius: isSelected ? 16 : 1,
            x: 0,
            y: isSelected ? 6 : 1
        )
        .offset(y: isSelected ? -2 : 0)
        .animation(.spring(duration: 0.15), value: isSelected)
    }
}

// MARK: - Day Timeline View

struct DayTimelineView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.theme) private var theme
    let day: TripDay
    let trip: Trip
    /// Ground-truth screen width passed in from TripDetailView's GeometryReader.
    /// Using this as an explicit frame bypasses every SwiftUI width-propagation
    /// issue (contextMenu wrappers, ZStack layering, etc.).
    let availableWidth: CGFloat
    let onAddTapped: () -> Void
    /// Called after an item is added, edited, or deleted — lets TripDetailView
    /// trigger a CloudKit sync if this is a shared trip.
    var onItemChanged: () -> Void = {}

    @State private var editingItem: ItineraryItem?
    @State private var lightboxImage: UIImage?
    @State private var lightboxTitle: String = ""

    /// True when this trip was shared with us — we can view but not edit.
    private var isReadOnly: Bool { !trip.isSharedByMe && trip.cloudKitRecordName != nil }

    var body: some View {
        let items = day.sortedItems
        // ── Outer ZStack with explicit dimensions ───────────────────────
        // ALL presentation modifiers live here — outside the scroll tree —
        // so SwiftUI cannot use them as size anchors for LazyVStack rows.
        ZStack {
            if items.isEmpty {
                emptyDayView
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                            TimelineItemRow(
                                item: item,
                                isLast: index == items.count - 1,
                                rowWidth: availableWidth,
                                onDelete: isReadOnly ? nil : {
                                    if let fn = item.details["photoFilename"]     { PhotoStore.delete(fn) }
                                    if let fn = item.details["notePhotoFilename"] { PhotoStore.delete(fn) }
                                    modelContext.delete(item)
                                    onItemChanged()
                                },
                                onPhotoTap: { img in
                                    lightboxImage = img
                                    lightboxTitle = item.title
                                }
                            )
                            .onTapGesture { if !isReadOnly { editingItem = item } }
                        }
                    }
                    .frame(width: availableWidth)
                    .padding(.top, 8)
                    .padding(.bottom, 130)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .fullScreenCover(isPresented: Binding(
            get: { lightboxImage != nil },
            set: { if !$0 { lightboxImage = nil } }
        )) {
            PhotoLightboxView(image: lightboxImage, title: lightboxTitle)
        }
        .sheet(isPresented: Binding(
            get: { editingItem != nil },
            set: { if !$0 { editingItem = nil } }
        )) {
            if let item = editingItem {
                if item.type == .flight {
                    FlightFormView(day: day, onSave: { editingItem = nil; onItemChanged() }, editingItem: item)
                } else if item.type == .note {
                    NoteFormView(day: day, onSave: { editingItem = nil; onItemChanged() }, editingItem: item)
                } else if item.type == .hotel {
                    HotelFormView(day: day, onSave: { editingItem = nil; onItemChanged() }, editingItem: item)
                } else {
                    NavigationStack {
                        ItemFormView(type: item.type, day: day, onSave: { editingItem = nil; onItemChanged() }, editingItem: item)
                    }
                }
            }
        }
    }

    private var emptyDayView: some View {
        VStack(spacing: 16) {
            Text(isReadOnly ? "Nothing planned for this day yet." : EmptyDayQuip.random())
                .font(.headline)
                .foregroundStyle(theme.ink2)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            if !isReadOnly {
                Button("Add something") { onAddTapped() }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(theme.accent, in: Capsule())
                    .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Timeline Item Row

struct TimelineItemRow: View {
    @Environment(\.theme) private var theme
    let item: ItineraryItem
    let isLast: Bool
    /// Ground-truth row width from TripDetailView's GeometryReader.
    /// Falls back to UIScreen.main.bounds.width so it is never 0 on
    /// the GeometryReader's first-pass render.
    let rowWidth: CGFloat
    /// Called when the user confirms deletion via the card's context menu.
    var onDelete: (() -> Void)? = nil
    var onPhotoTap: ((UIImage?) -> Void)? = nil

    @State private var photoImage:        UIImage?
    @State private var showingAddressCard = false

    private var tint: ItemTint { item.type.tint }

    // Outer padding (leading + trailing) + rail width + gap between rail and card
    private static let outerPad: CGFloat  = 16 + 16
    private static let railWidth: CGFloat = 56
    private static let railGap: CGFloat   = 10

    /// Card width computed from a reliable row width.
    /// Uses UIScreen.main.bounds.width as a fallback so the first
    /// GeometryReader pass (which reports 0) never collapses the layout.
    private var cardWidth: CGFloat {
        let w = rowWidth > 0 ? rowWidth : UIScreen.main.bounds.width
        return max(0, w - Self.outerPad - Self.railWidth - Self.railGap)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            // ── Left rail: time text (44pt) + dot+line zone (12pt) ──
            HStack(alignment: .top, spacing: 0) {
                // Time text — right-aligned in 44pt column
                VStack(alignment: .trailing, spacing: 1) {
                    if let time = item.time {
                        let parts = timeComponents(time)
                        Text(parts.hhmm)
                            .font(.system(size: 12, weight: .semibold).monospacedDigit())
                            .foregroundStyle(theme.ink)
                        Text(parts.ampm)
                            .font(.system(size: 10))
                            .foregroundStyle(theme.ink3)
                    } else {
                        Text("ALL DAY")
                            .font(.system(size: 10, weight: .medium))
                            .tracking(0.5)
                            .foregroundStyle(theme.ink3)
                    }
                }
                .padding(.top, 14)
                .frame(width: 44, alignment: .trailing)

                // Dot + vertical rail in the 12pt zone
                ZStack(alignment: .top) {
                    // Dot: top at y=18, center at y=23, bottom at y=28
                    Circle()
                        .fill(tint.fg)
                        .frame(width: 10, height: 10)
                        .overlay(Circle().stroke(theme.bg, lineWidth: 2))
                        .padding(.top, 18)
                        .frame(maxWidth: .infinity)
                    // Rail line: starts at dot bottom (y=28), extends to item bottom
                    if !isLast {
                        Rectangle()
                            .fill(theme.divider)
                            .frame(width: 2)
                            .frame(maxHeight: .infinity)
                            .padding(.top, 28)
                            .frame(maxWidth: .infinity)
                    }
                }
                .frame(width: 12)
            }
            .frame(width: 56)

            // ── Item card — explicit pixel width, applied INSIDE this body
            //    so the contextMenu wrapper that DayTimelineView adds cannot
            //    intercept the size proposal and let the card grow unconstrained.
            itemCard
                .frame(width: cardWidth)
                .padding(.leading, 10)
                .padding(.bottom, 14)
        }
        .padding(.leading, 16)
        .padding(.trailing, 16)
        .task(id: item.id) {
            guard item.type == .journal,
                  let filename = item.details["photoFilename"],
                  !filename.isEmpty else { return }
            let data = await Task.detached(priority: .userInitiated) {
                PhotoStore.loadData(filename)
            }.value
            if let d = data { photoImage = UIImage(data: d) }
        }
    }

    private var itemCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                // Type chip (28pt, 9pt radius, tinted)
                ZStack {
                    RoundedRectangle(cornerRadius: 9)
                        .fill(tint.bg)
                        .frame(width: 28, height: 28)
                    Image(systemName: item.type.sfSymbol)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(tint.fg)
                }

                // Content — takes all remaining width; photo thumbnail sits after it
                VStack(alignment: .leading, spacing: 2) {
                    // Title
                    Text(item.title.isEmpty ? item.type.label : item.title)
                        .font(.system(size: 16, weight: .semibold))
                        .tracking(-0.2)
                        .foregroundStyle(theme.ink)
                        .lineLimit(2)

                    // Tinted sub-line
                    if let sub = tintedSubLine {
                        Text(sub)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(tint.fg)
                    }

                    // Location / secondary detail
                    // Tappable with a pin icon when Maps can handle this item type.
                    if let where_ = locationLine {
                        HStack(spacing: 6) {
                            if let url = mapsURL {
                                Button { UIApplication.shared.open(url) } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "location.fill")
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundStyle(theme.accent)
                                        Text(where_)
                                            .font(.system(size: 13))
                                            .foregroundStyle(theme.ink2)
                                            .lineLimit(1)
                                    }
                                }
                                .buttonStyle(.plain)
                            } else {
                                Text(where_)
                                    .font(.system(size: 13))
                                    .foregroundStyle(theme.ink2)
                                    .lineLimit(1)
                            }

                            if hasShowableAddress {
                                Button { showingAddressCard = true } label: {
                                    Text("Show")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(theme.accent)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(theme.accentSoft, in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Notes / summary
                    if let notes = item.notes, !notes.isEmpty {
                        Text(notes)
                            .font(.system(size: 13))
                            .foregroundStyle(theme.ink2)
                            .lineSpacing(3.2)
                            .lineLimit(3)
                            .padding(.top, 4)
                    }

                    // Confirmation
                    if let conf = item.confirmationNumber, !conf.isEmpty {
                        Text("Conf: \(conf)")
                            .font(.system(size: 12))
                            .foregroundStyle(theme.ink3)
                            .padding(.top, 2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // Photo thumbnail (journal items only)
                if item.type == .journal, let img = photoImage {
                    Button {
                        onPhotoTap?(photoImage)
                    } label: {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 64, height: 64)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .strokeBorder(Color.black.opacity(0.06), lineWidth: 0.5)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.03), radius: 1, x: 0, y: 1)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Color.black.opacity(0.04), lineWidth: 0.5)
        )
        // contextMenu lives HERE — inside the card — so that frame(width: cardWidth)
        // applied from TimelineItemRow.body wraps it from the outside.  That explicit
        // outer frame stops contextMenu from inflating the size it reports to the VStack,
        // which was the root cause of the iOS 26 right-overflow bug.
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .contextMenu {
            if let url = mapsURL {
                Button { UIApplication.shared.open(url) } label: {
                    Label("Open in Maps", systemImage: "map")
                }
            }
            if let del = onDelete {
                Button(role: .destructive, action: del) {
                    Label("Delete", systemImage: "trash")
                }
            }
        }
        .sheet(isPresented: $showingAddressCard) {
            if let addr = showableAddress {
                AddressCardSheet(itemTitle: item.title, address: addr)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.hidden)
            }
        }
    }

    // MARK: - Sub-line helpers

    /// Primary tinted sub-line (type-specific)
    private var tintedSubLine: String? {
        switch item.type {
        case .flight:
            let o = item.details["origin"] ?? ""
            let d = item.details["destination"] ?? ""
            let fn = item.details["flightNumber"] ?? ""
            let parts = [o.isEmpty ? nil : o, d.isEmpty ? nil : "→ \(d)", fn.isEmpty ? nil : fn]
                .compactMap { $0 }
            return parts.isEmpty ? nil : parts.joined(separator: " ")
        case .hotel:
            let cin = item.details["checkInDate"] ?? ""
            let cout = item.details["checkOutDate"] ?? ""
            if !cin.isEmpty && !cout.isEmpty { return "Check-in \(cin) · out \(cout)" }
            if !cin.isEmpty { return "Check-in \(cin)" }
            if let nights = item.details["nights"], !nights.isEmpty { return "\(nights) nights" }
            return nil
        case .restaurant:
            let parts = [
                item.details["partySize"].map { "\($0) guests" },
                item.details["cuisine"]
            ].compactMap { $0 }.filter { !$0.isEmpty }
            return parts.isEmpty ? nil : parts.joined(separator: " · ")
        case .activity:
            return item.details["duration"]
        case .car:
            return item.details["company"]
        case .transport:
            let f = item.details["from"] ?? ""; let t = item.details["to"] ?? ""
            if !f.isEmpty || !t.isEmpty { return "\(f) → \(t)" }
            return item.details["transportType"]
        case .cruise:
            return item.details["shipName"]
        case .note, .place, .journal:
            return nil
        }
    }

    // MARK: - Maps integration

    /// Builds an Apple Maps URL for this item when it has usable location data.
    /// Hotels use stored lat/lng for a precise pin drop; other types fall back to
    /// an address/name query which Maps resolves on its own.
    private var mapsURL: URL? {
        func encode(_ s: String) -> String {
            s.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? s
        }
        switch item.type {
        case .hotel:
            let lat = Double(item.details["latitude"]  ?? "") ?? 0
            let lon = Double(item.details["longitude"] ?? "") ?? 0
            let name = item.details["locationName"] ?? item.title
            if lat != 0, lon != 0 {
                // Exact pin — best handoff Maps can do
                return URL(string: "maps://?ll=\(lat),\(lon)&q=\(encode(name))")
            }
            if let addr = item.details["address"], !addr.isEmpty {
                return URL(string: "maps://?q=\(encode("\(name) \(addr)"))")
            }
            return nil
        case .restaurant, .place:
            guard let addr = item.details["address"], !addr.isEmpty else { return nil }
            return URL(string: "maps://?q=\(encode("\(item.title) \(addr)"))")
        case .activity:
            guard let loc = item.details["location"], !loc.isEmpty else { return nil }
            return URL(string: "maps://?q=\(encode("\(item.title) \(loc)"))")
        case .car:
            guard let loc = item.details["pickupLocation"], !loc.isEmpty else { return nil }
            return URL(string: "maps://?q=\(encode(loc))")
        default:
            return nil
        }
    }

    /// The raw address string to display in the large address card, when available.
    private var showableAddress: String? {
        switch item.type {
        case .hotel, .restaurant, .place:
            return item.details["address"].flatMap { $0.isEmpty ? nil : $0 }
        case .activity:
            return item.details["location"].flatMap { $0.isEmpty ? nil : $0 }
        case .car:
            return item.details["pickupLocation"].flatMap { $0.isEmpty ? nil : $0 }
        default:
            return nil
        }
    }

    private var hasShowableAddress: Bool { showableAddress != nil }

    /// Secondary location/address line
    private var locationLine: String? {
        switch item.type {
        case .flight:
            let seat = item.details["seat"] ?? ""
            let terminal = item.details["terminal"] ?? ""
            let parts = [seat.isEmpty ? nil : "Seat \(seat)", terminal.isEmpty ? nil : "Terminal \(terminal)"]
                .compactMap { $0 }
            return parts.isEmpty ? nil : parts.joined(separator: " · ")
        case .hotel:
            return item.details["address"]
        case .restaurant:
            return item.details["address"]
        case .activity:
            return item.details["location"]
        case .car:
            return item.details["pickupLocation"].map { "Pickup: \($0)" }
        case .cruise:
            let cabin = item.details["cabin"] ?? ""
            return cabin.isEmpty ? nil : "Cabin \(cabin)"
        case .note:
            return item.details["content"].flatMap { c in c.isEmpty ? nil : String(c.prefix(120)) }
        case .place:
            return item.details["address"]
        case .journal:
            return item.details["content"].flatMap { c in c.isEmpty ? nil : String(c.prefix(120)) }
        case .transport:
            return nil
        }
    }

    private func timeComponents(_ date: Date) -> (hhmm: String, ampm: String) {
        let cal = Calendar.current
        let h = cal.component(.hour, from: date)
        let m = cal.component(.minute, from: date)
        let hour12 = h % 12 == 0 ? 12 : h % 12
        let ampm = h < 12 ? "AM" : "PM"
        let hhmm = String(format: "%d:%02d", hour12, m)
        return (hhmm, ampm)
    }
}

// MARK: - SF Symbol per ItemType

extension ItemType {
    var sfSymbol: String {
        switch self {
        case .flight:     return "airplane"
        case .hotel:      return "building.2.fill"
        case .restaurant: return "fork.knife"
        case .activity:   return "ticket"
        case .car:        return "car.fill"
        case .transport:  return "tram.fill"
        case .cruise:     return "ferry.fill"
        case .note:       return "note.text"
        case .place:      return "mappin.and.ellipse"
        case .journal:    return "camera.fill"
        }
    }
}

// MARK: - Empty Day Quips

private enum EmptyDayQuip {
    static let quips = [
        "This day is a blank canvas. 🎨",
        "Wide open. Like your overhead bin before everyone else boards.",
        "Nothing yet — but the croissants aren't going to eat themselves.",
        "Suspiciously free. Are you sure you're on vacation?",
        "A perfectly empty day. Very European of you.",
        "No plans. Maximum potential.",
        "This day is waiting for its glow-up.",
        "Empty calendar = full possibility. Or a very long nap.",
        "Nothing booked. Bold move.",
        "The itinerary fairy hasn't visited yet.",
        "Zero plans. Infinite snack breaks.",
        "This day is wide open. Plot twist: add something!",
        "Agenda: TBD. Vibes: immaculate.",
        "Still loading… just like the hotel WiFi.",
    ]
    static func random() -> String { quips.randomElement() ?? "Nothing planned yet." }
}

// MARK: - Photo Lightbox

struct PhotoLightboxView: View {
    let image: UIImage?
    let title: String
    @Environment(\.dismiss) private var dismiss

    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let img = image {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .scaleEffect(scale)
                    .offset(offset)
                    .gesture(
                        MagnificationGesture()
                            .onChanged { value in
                                scale = max(1.0, lastScale * value)
                            }
                            .onEnded { _ in
                                lastScale = scale
                                if scale < 1.0 {
                                    withAnimation(.spring(duration: 0.3)) {
                                        scale = 1.0; offset = .zero
                                    }
                                    lastScale = 1.0; lastOffset = .zero
                                }
                            }
                    )
                    .simultaneousGesture(
                        DragGesture()
                            .onChanged { value in
                                if scale > 1.0 {
                                    offset = CGSize(
                                        width: lastOffset.width + value.translation.width,
                                        height: lastOffset.height + value.translation.height
                                    )
                                } else {
                                    // Swipe down to dismiss when not zoomed
                                    offset = CGSize(width: 0, height: value.translation.height)
                                }
                            }
                            .onEnded { value in
                                if scale <= 1.0 && value.translation.height > 80 {
                                    dismiss()
                                } else if scale > 1.0 {
                                    lastOffset = offset
                                } else {
                                    withAnimation(.spring(duration: 0.25)) { offset = .zero }
                                    lastOffset = .zero
                                }
                            }
                    )
                    .onTapGesture(count: 2) {
                        withAnimation(.spring(duration: 0.3)) {
                            if scale > 1.0 { scale = 1.0; offset = .zero; lastScale = 1.0; lastOffset = .zero }
                            else { scale = 2.5; lastScale = 2.5 }
                        }
                    }
            } else {
                ProgressView().tint(.white)
            }

            // Close button
            VStack {
                HStack {
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                            .background(Color.white.opacity(0.20), in: Circle())
                    }
                    .padding(.trailing, 20)
                    .padding(.top, 60)
                }
                Spacer()
                // Title at bottom
                if !title.isEmpty {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 40)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .ignoresSafeArea()
        .statusBarHidden()
    }
}
