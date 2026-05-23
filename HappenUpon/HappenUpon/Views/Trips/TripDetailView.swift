import CloudKit
import SwiftUI
import SwiftData

struct TripDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var store: StoreService
    let trip: Trip

    @State private var selectedDayIndex = 0
    @State private var showingAddItem = false
    @State private var showingExport = false
    @State private var showingEditTrip = false
    @State private var showingPaywall = false

    // Sharing
    @State private var shareError: String? = nil
    @State private var isSyncing = false
    @State private var shareLink: URL? = nil
    @State private var showingShareLink = false

    private var sortedDays: [TripDay] { trip.sortedDays }

    private var selectedDay: TripDay? {
        guard selectedDayIndex < sortedDays.count else { return nil }
        return sortedDays[selectedDayIndex]
    }

    var body: some View {
        VStack(spacing: 0) {
            if !sortedDays.isEmpty {
                daySelector
                Divider()
            }
            if let day = selectedDay {
                DayTimelineView(day: day, trip: trip, onAddTapped: { showingAddItem = true })
            }
        }
        .navigationTitle(trip.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button { showingEditTrip = true } label: {
                    Label("Edit Trip", systemImage: "pencil")
                }
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                // Share / collaboration button
                shareToolbarButton

                Button { showingExport = true } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                Button { showingAddItem = true } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                }
            }
        }
        .sheet(isPresented: $showingAddItem) {
            if let day = selectedDay {
                AddItemSheet(day: day, trip: trip)
            }
        }
        .sheet(isPresented: $showingExport) {
            ExportView(trip: trip)
        }
        .sheet(isPresented: $showingEditTrip) {
            EditTripView(trip: trip)
        }
        .sheet(isPresented: $showingPaywall) {
            PaywallView()
        }
        .alert("Share Error", isPresented: Binding(
            get: { shareError != nil },
            set: { if !$0 { shareError = nil } }
        )) {
            Button("OK", role: .cancel) { shareError = nil }
        } message: {
            Text(shareError ?? "")
        }
        .alert("Link Copied!", isPresented: $showingShareLink) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(shareLink?.absoluteString ?? "Share link ready.")
        }
        .onAppear { jumpToCurrentDay() }
    }

    // MARK: - Share toolbar button

    @ViewBuilder
    private var shareToolbarButton: some View {
        if trip.cloudKitRecordName != nil {
            // Trip is already connected to CloudKit
            Menu {
                if trip.isSharedByMe {
                    Button {
                        copyShareLink()
                    } label: {
                        Label(isSyncing ? "Generating…" : "Copy Share Link", systemImage: "link")
                    }
                    .disabled(isSyncing)
                    Button {
                        Task {
                            isSyncing = true
                            await CloudKitSharingService.shared.syncToCloud(trip)
                            isSyncing = false
                        }
                    } label: {
                        Label(isSyncing ? "Syncing…" : "Sync Changes", systemImage: "arrow.triangle.2.circlepath")
                    }
                    .disabled(isSyncing)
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
                    }
                    .disabled(isSyncing)
                }
            } label: {
                Image(systemName: "person.2.circle.fill")
                    .foregroundStyle(.green)
            }
        } else {
            // Not yet shared
            Button {
                guard store.isPro else { showingPaywall = true; return }
                presentSharing()
            } label: {
                Image(systemName: "person.crop.circle.badge.plus")
            }
        }
    }

    private func presentSharing() {
        CloudSharingPresenter.present(trip: trip) { }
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

                // share.url can be nil right after save — fetch fresh to get it
                let resolvedURL: URL?
                if let u = share.url {
                    resolvedURL = u
                } else {
                    let fetched = try await CloudKitSharingService.shared.fetchShare(recordID: share.recordID)
                    resolvedURL = fetched?.url
                }

                await MainActor.run {
                    isSyncing = false
                    print("🔗 Share URL: \(resolvedURL?.absoluteString ?? "nil")")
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

    private var daySelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(sortedDays.enumerated()), id: \.offset) { index, day in
                    DayPill(day: day, dayNumber: index + 1, isSelected: index == selectedDayIndex)
                        .onTapGesture { withAnimation(.easeInOut(duration: 0.15)) { selectedDayIndex = index } }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
        }
    }

    private func jumpToCurrentDay() {
        let today = Calendar.current.startOfDay(for: Date())
        if let index = sortedDays.firstIndex(where: { Calendar.current.startOfDay(for: $0.date) == today }) {
            selectedDayIndex = index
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

// MARK: - Day Pill

struct DayPill: View {
    let day: TripDay
    let dayNumber: Int
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 2) {
            Text("Day \(dayNumber)")
                .font(.caption.weight(.semibold))
            Text(day.date, format: .dateTime.month(.abbreviated).day())
                .font(.caption2)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(isSelected ? Color.accentColor : Color.secondary.opacity(0.12), in: Capsule())
        .foregroundStyle(isSelected ? .white : .primary)
    }
}

// MARK: - Day Timeline

struct DayTimelineView: View {
    @Environment(\.modelContext) private var modelContext
    let day: TripDay
    let trip: Trip
    let onAddTapped: () -> Void

    @State private var editingItem: ItineraryItem?

    var body: some View {
        let items = day.sortedItems
        Group {
            if items.isEmpty {
                VStack(spacing: 16) {
                    Text(EmptyDayQuip.random())
                        .font(.headline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                    Button("Add something") { onAddTapped() }
                        .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(items) { item in
                        ItineraryItemRow(item: item)
                            .contentShape(Rectangle())
                            .onTapGesture { editingItem = item }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    if let filename = item.details["photoFilename"] {
                                        PhotoStore.delete(filename)
                                    }
                                    modelContext.delete(item)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                }
                .listStyle(.plain)
            }
        }
        .sheet(isPresented: Binding(get: { editingItem != nil }, set: { if !$0 { editingItem = nil } })) {
            if let item = editingItem {
                NavigationStack {
                    ItemFormView(type: item.type, day: day, onSave: { editingItem = nil }, editingItem: item)
                }
            }
        }
    }
}
