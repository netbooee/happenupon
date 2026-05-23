import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct TripsView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var store: StoreService
    @EnvironmentObject private var appDelegate: AppDelegate
    @Query(sort: \Trip.startDate) private var trips: [Trip]
    @State private var showingCreateTrip = false
    @State private var showingPaywall = false
    @State private var showingImportPicker = false
    @State private var importError: String?
    @State private var importSuccess: String?
    @State private var tripToDelete: Trip?
    @AppStorage("sampleTripInserted") private var sampleTripInserted = false

    private let freeTripsAllowed = 2

    private var activeTrips:   [Trip] { trips.filter(\.isActive) }
    private var upcomingTrips: [Trip] { trips.filter(\.isUpcoming) }
    private var pastTrips:     [Trip] { trips.filter(\.isPast) }

    /// Free-tier limit — sample trips never count
    private var activeAndUpcomingCount: Int {
        (activeTrips + upcomingTrips).filter { !$0.isSample }.count
    }

    var body: some View {
        NavigationStack {
            Group {
                if trips.isEmpty {
                    emptyState
                } else {
                    tripList
                }
            }
            .navigationTitle("My Trips")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingImportPicker = true
                    } label: {
                        Image(systemName: "square.and.arrow.down")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { handleNewTrip() } label: {
                        Image(systemName: "plus")
                            .fontWeight(.semibold)
                    }
                }
            }
            .sheet(isPresented: $showingCreateTrip) {
                CreateTripView()
            }
            .sheet(isPresented: $showingPaywall) {
                PaywallView()
            }
            .sheet(isPresented: $showingImportPicker) {
                TripImportPicker { url in
                    importTrip(from: url)
                }
            }
            .alert("Import Failed", isPresented: Binding(
                get: { importError != nil },
                set: { if !$0 { importError = nil } }
            )) {
                Button("OK", role: .cancel) { importError = nil }
            } message: {
                Text(importError ?? "")
            }
            .alert("Trip Imported!", isPresented: Binding(
                get: { importSuccess != nil },
                set: { if !$0 { importSuccess = nil } }
            )) {
                Button("OK", role: .cancel) { importSuccess = nil }
            } message: {
                Text(importSuccess ?? "")
            }
            .onAppear {
                if !sampleTripInserted {
                    SampleTripData.insert(into: modelContext)
                    sampleTripInserted = true
                }
            }
            .onChange(of: appDelegate.pendingShareMetadata) { _, metadata in
                guard let metadata else { return }
                Task {
                    await CloudKitSharingService.shared.acceptAndImport(
                        metadata: metadata,
                        into: modelContext
                    )
                    appDelegate.pendingShareMetadata = nil
                }
            }
        }
    }

    private var tripList: some View {
        List {
            // Free-tier usage banner
            if !store.isPro && activeAndUpcomingCount >= freeTripsAllowed {
                Section {
                    Button { showingPaywall = true } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "star.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.yellow)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Upgrade to Pro")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.primary)
                                Text("You're using \(activeAndUpcomingCount) of \(freeTripsAllowed) free trips. Unlock unlimited.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }

            if !activeTrips.isEmpty {
                Section("Now") {
                    ForEach(activeTrips) { trip in
                        NavigationLink { TripDetailView(trip: trip) } label: { TripRowView(trip: trip) }
                            .swipeActions { deleteButton(trip) }
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    }
                }
            }
            if !upcomingTrips.isEmpty {
                Section("Upcoming") {
                    ForEach(upcomingTrips) { trip in
                        NavigationLink { TripDetailView(trip: trip) } label: { TripRowView(trip: trip) }
                            .swipeActions { deleteButton(trip) }
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    }
                }
            }
            if !pastTrips.isEmpty {
                Section("Past") {
                    ForEach(pastTrips) { trip in
                        NavigationLink { TripDetailView(trip: trip) } label: { TripRowView(trip: trip) }
                            .swipeActions { deleteButton(trip) }
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    }
                }
            }
        }
        .listStyle(.plain)
    }

    private func handleNewTrip() {
        if !store.isPro && activeAndUpcomingCount >= freeTripsAllowed {
            showingPaywall = true
        } else {
            showingCreateTrip = true
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Text("🗺️")
                .font(.system(size: 64))
            Text("No trips yet")
                .font(.title2)
                .fontWeight(.semibold)
            Text("Tap + to plan your first adventure")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("Create a Trip") { handleNewTrip() }
                .buttonStyle(.borderedProminent)
                .padding(.top, 8)
        }
    }

    private func deleteButton(_ trip: Trip) -> some View {
        Button(role: .destructive) {
            modelContext.delete(trip)
        } label: {
            Label("Delete", systemImage: "trash")
        }
    }

    private func importTrip(from url: URL) {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }

        guard let data = try? Data(contentsOf: url) else {
            importError = "Couldn't read the file."
            return
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let export = try? decoder.decode(TripExport.self, from: data) else {
            importError = "File doesn't look like a HappenUpon backup. Make sure you chose the right .json file."
            return
        }

        // Insert trip
        let trip = Trip(
            name:        export.name,
            destination: export.destination,
            emoji:       export.emoji,
            startDate:   export.startDate,
            endDate:     export.endDate
        )
        modelContext.insert(trip)

        for dayExport in export.days {
            let day = TripDay(date: dayExport.date)
            day.trip = trip
            trip.days.append(day)
            modelContext.insert(day)

            for itemExport in dayExport.items {
                let item = ItineraryItem(
                    type:  ItemType(rawValue: itemExport.type) ?? .note,
                    title: itemExport.title,
                    time:  itemExport.time
                )
                item.confirmationNumber = itemExport.confirmationNumber
                item.notes              = itemExport.notes
                item.details            = itemExport.details
                item.day                = day
                day.items.append(item)
                modelContext.insert(item)
            }
        }

        try? modelContext.save()
        importSuccess = "\(export.emoji) \(export.name) has been restored."
    }
}

// MARK: - Document Picker

struct TripImportPicker: UIViewControllerRepresentable {
    let onPick: (URL) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [UTType.json])
        picker.delegate = context.coordinator
        picker.allowsMultipleSelection = false
        return picker
    }

    func updateUIViewController(_ vc: UIDocumentPickerViewController, context: Context) {}

    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onPick: (URL) -> Void
        private var hasFired = false          // prevent double-fire on SwiftUI re-render
        init(onPick: @escaping (URL) -> Void) { self.onPick = onPick }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard !hasFired, let url = urls.first else { return }
            hasFired = true
            onPick(url)
        }
    }
}

// MARK: - Trip Row

struct TripRowView: View {
    let trip: Trip

    private var allItems: [ItineraryItem] {
        trip.days.flatMap(\.items)
    }

    private func count(of type: ItemType) -> Int {
        allItems.filter { $0.type == type }.count
    }

    private var dateRangeText: String {
        let formatter = DateIntervalFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: trip.startDate, to: trip.endDate)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(trip.emoji)
                    .font(.title2)
                Text(trip.name)
                    .font(.headline)
                if trip.isSample {
                    Text("SAMPLE")
                        .font(.system(size: 9, weight: .bold))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Color.orange.opacity(0.15), in: Capsule())
                        .foregroundStyle(.orange)
                }
                if trip.cloudKitRecordName != nil {
                    Image(systemName: trip.isSharedByMe ? "person.2.fill" : "person.2")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
                Spacer()
            }
            Text(dateRangeText)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            let badges: [(ItemType, Int)] = [
                (.flight, count(of: .flight)),
                (.hotel, count(of: .hotel)),
                (.restaurant, count(of: .restaurant)),
                (.activity, count(of: .activity))
            ].filter { $0.1 > 0 }

            if !badges.isEmpty {
                HStack(spacing: 12) {
                    ForEach(badges, id: \.0) { type, n in
                        HStack(spacing: 3) {
                            Text(type.emoji)
                            Text("\(n)")
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.06), radius: 4, x: 0, y: 2)
    }
}

