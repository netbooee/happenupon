import SwiftUI
import SwiftData
import PhotosUI
import UniformTypeIdentifiers

struct TripsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.theme) private var theme
    @EnvironmentObject private var store: StoreService
    @EnvironmentObject private var appDelegate: AppDelegate
    @Query(sort: \Trip.startDate) private var trips: [Trip]
    @State private var showingCreateTrip = false
    @State private var showingPaywall = false
    @State private var showingImportPicker = false
    @State private var importError: String?
    @State private var importSuccess: String?
    @AppStorage("sampleTripInserted") private var sampleTripInserted = false

    private let freeTripsAllowed = 3

    private var activeTrips:   [Trip] { trips.filter(\.isActive) }
    private var upcomingTrips: [Trip] { trips.filter(\.isUpcoming) }
    private var pastTrips:     [Trip] { trips.filter { $0.isPast && !$0.isSample } }

    private var activeAndUpcomingCount: Int {
        (activeTrips + upcomingTrips).filter { !$0.isSample }.count
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                theme.bg.ignoresSafeArea()

                ScrollView {
                    LazyVStack(spacing: 0, pinnedViews: []) {
                        // Free tier nudge
                        if !store.isPro && activeAndUpcomingCount >= freeTripsAllowed {
                            proNudgeBanner
                                .padding(.horizontal, 16)
                                .padding(.top, 8)
                                .padding(.bottom, 4)
                        }

                        // NOW section
                        if !activeTrips.isEmpty {
                            sectionEyebrow("NOW")
                            ForEach(activeTrips) { trip in
                                NavigationLink { TripDetailView(trip: trip) } label: {
                                    NowHeroCard(trip: trip)
                                }
                                .buttonStyle(.plain)
                                .padding(.horizontal, 16)
                                .padding(.bottom, 12)
                                .contextMenu { deleteContextMenu(trip) }
                            }
                        }

                        // UPCOMING section
                        if !upcomingTrips.isEmpty {
                            HStack {
                                sectionEyebrow("UPCOMING · \(upcomingTrips.count)")
                                Spacer()
                            }
                            ForEach(upcomingTrips) { trip in
                                NavigationLink { TripDetailView(trip: trip) } label: {
                                    UpcomingHeroCard(trip: trip)
                                }
                                .buttonStyle(.plain)
                                .padding(.horizontal, 16)
                                .padding(.bottom, 10)
                                .contextMenu { deleteContextMenu(trip) }
                            }
                        }

                        // PAST section
                        if !pastTrips.isEmpty {
                            sectionEyebrow("PAST · \(pastTrips.count)")
                            PastTripsList(trips: pastTrips, onDelete: deleteTrip)
                                .padding(.horizontal, 16)
                                .padding(.bottom, 12)
                        }

                        Spacer().frame(height: 100) // tab bar clearance
                    }
                    .padding(.top, 8)
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Trips")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showingImportPicker = true } label: {
                        Image(systemName: "square.and.arrow.down")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { handleNewTrip() } label: {
                        Image(systemName: "plus").fontWeight(.semibold)
                    }
                }
            }
            .sheet(isPresented: $showingCreateTrip) { CreateTripView() }
            .sheet(isPresented: $showingPaywall) { PaywallView() }
            .sheet(isPresented: $showingImportPicker) {
                TripImportPicker { url in importTrip(from: url) }
            }
            .alert("Import Failed", isPresented: Binding(
                get: { importError != nil },
                set: { if !$0 { importError = nil } }
            )) {
                Button("OK", role: .cancel) { importError = nil }
            } message: { Text(importError ?? "") }
            .alert("Trip Imported!", isPresented: Binding(
                get: { importSuccess != nil },
                set: { if !$0 { importSuccess = nil } }
            )) {
                Button("OK", role: .cancel) { importSuccess = nil }
            } message: { Text(importSuccess ?? "") }
            .onAppear {
                if !sampleTripInserted {
                    SampleTripData.insert(into: modelContext)
                    sampleTripInserted = true
                }
            }
            // task(id:) is used instead of onChange because it fires both when the view
            // first appears AND on subsequent changes — preventing the race condition where
            // pendingShareMetadata is already set before TripsView finishes loading.
            .task(id: appDelegate.pendingShareMetadata) {
                guard let metadata = appDelegate.pendingShareMetadata else { return }
                await CloudKitSharingService.shared.acceptAndImport(metadata: metadata, into: modelContext)
                appDelegate.pendingShareMetadata = nil
                if let error = CloudKitSharingService.shared.errorMessage {
                    importError = error
                } else {
                    importSuccess = "Trip added to your account successfully! 🎉"
                }
            }
        }
    }

    // MARK: - Section eyebrow

    @ViewBuilder
    private func sectionEyebrow(_ text: String) -> some View {
        HStack {
            Text(text)
                .font(.caption.bold())
                .tracking(0.12 * 11)
                .foregroundStyle(theme.ink3)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.top, 20)
        .padding(.bottom, 8)
    }

    // MARK: - Pro nudge

    private var proNudgeBanner: some View {
        Button { showingPaywall = true } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(theme.accentSoft)
                        .frame(width: 36, height: 36)
                    Image(systemName: "sparkles")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(theme.accent)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Upgrade to Pro")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.ink)
                    Text("You've used \(activeAndUpcomingCount) of \(freeTripsAllowed) free trips. Unlock unlimited.")
                        .font(.caption)
                        .foregroundStyle(theme.ink2)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(theme.ink3)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(theme.divider, lineWidth: 0.5))
            .shadow(color: .black.opacity(0.04), radius: 1, x: 0, y: 1)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Context menu delete

    @ViewBuilder
    private func deleteContextMenu(_ trip: Trip) -> some View {
        Button(role: .destructive) { deleteTrip(trip) } label: {
            Label("Delete Trip", systemImage: "trash")
        }
    }

    private func deleteTrip(_ trip: Trip) {
        modelContext.delete(trip)
    }

    // MARK: - Helpers

    private func handleNewTrip() {
        if !store.isPro && activeAndUpcomingCount >= freeTripsAllowed {
            showingPaywall = true
        } else {
            showingCreateTrip = true
        }
    }

    private func importTrip(from url: URL) {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { importError = "Couldn't read the file."; return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let export = try? decoder.decode(TripExport.self, from: data) else {
            importError = "File doesn't look like a HappenUpon backup."
            return
        }
        let trip = Trip(name: export.name, destination: export.destination, emoji: export.emoji,
                        startDate: export.startDate, endDate: export.endDate)
        modelContext.insert(trip)
        for dayExport in export.days {
            let day = TripDay(date: dayExport.date)
            day.trip = trip; trip.days = (trip.days ?? []) + [day]; modelContext.insert(day)
            for itemExport in dayExport.items {
                let item = ItineraryItem(type: ItemType(rawValue: itemExport.type) ?? .note,
                                         title: itemExport.title, time: itemExport.time)
                item.confirmationNumber = itemExport.confirmationNumber
                item.notes = itemExport.notes; item.details = itemExport.details
                item.day = day; day.items = (day.items ?? []) + [item]; modelContext.insert(item)
            }
        }
        try? modelContext.save()
        importSuccess = "\(export.emoji) \(export.name) has been restored."
    }
}

// MARK: - Hero Photo Background

struct TripHeroBackground: View {
    let trip: Trip
    let height: CGFloat

    // Load asynchronously to avoid blocking the render pass
    @State private var heroImage: UIImage?

    var body: some View {
        Group {
            if let img = heroImage {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
            } else {
                gradientFallback
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipped()
        .task(id: "\(trip.heroPhotoURL)|\(trip.heroImageData != nil)") {
            // Capture values on main actor before detaching (Trip is non-Sendable)
            let urlToLoad = trip.heroPhotoURL
            let fallbackData = trip.heroImageData

            // 1. Try local file — fastest path, file already on this device
            if !urlToLoad.isEmpty {
                let data = await Task.detached(priority: .userInitiated) {
                    HeroPhotoService.loadData(urlToLoad)
                }.value
                if let d = data { heroImage = UIImage(data: d); return }
            }

            // 2. Fall back to heroImageData synced from another device via CloudKit.
            //    Restore the local file so future launches skip this fallback.
            if let d = fallbackData {
                heroImage = UIImage(data: d)
                if let img = heroImage { _ = HeroPhotoService.save(img, for: trip.id) }
                return
            }

            heroImage = nil
        }
    }

    private var gradientFallback: some View {
        LinearGradient(
            colors: DestinationGradient.colors(for: trip.destination.isEmpty ? trip.name : trip.destination),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

// MARK: - Now Hero Card (270pt)

struct NowHeroCard: View {
    @Environment(\.theme) private var theme
    let trip: Trip

    @State private var photoItem: PhotosPickerItem?

    private var allItems: [ItineraryItem] { (trip.days ?? []).flatMap { $0.items ?? [] } }
    private func count(of type: ItemType) -> Int { allItems.filter { $0.type == type }.count }

    private var dayNumber: Int {
        let days = Calendar.current.dateComponents([.day], from: trip.startDate, to: Date()).day ?? 0
        return max(1, days + 1)
    }

    private var totalDays: Int {
        let days = Calendar.current.dateComponents([.day], from: trip.startDate, to: trip.endDate).day ?? 0
        return days + 1
    }

    var body: some View {
        VStack(spacing: 0) {
            // Photo section
            ZStack(alignment: .bottom) {
                TripHeroBackground(trip: trip, height: 270)

                // Gradient overlay
                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(0.32), location: 0),
                        .init(color: .clear, location: 0.25),
                        .init(color: .clear, location: 0.55),
                        .init(color: .black.opacity(0.72), location: 1)
                    ],
                    startPoint: .top, endPoint: .bottom
                )

                // Top pills
                VStack {
                    HStack(spacing: 8) {
                        // Live pill
                        HStack(spacing: 5) {
                            Circle().fill(Color(hex: "#43d471")).frame(width: 7, height: 7)
                            Text("TODAY · DAY \(dayNumber) OF \(totalDays)")
                                .font(.system(size: 11, weight: .semibold))
                                .tracking(0.5)
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.ultraThinMaterial, in: Capsule())

                        Spacer()

                        // Location chip
                        if !trip.destination.isEmpty {
                            HStack(spacing: 4) {
                                Text("📍")
                                    .font(.system(size: 11))
                                Text(trip.destination)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.black.opacity(0.32), in: Capsule())
                        }

                        // Camera button
                        PhotosPicker(selection: $photoItem, matching: .images) {
                            Image(systemName: "camera.fill")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white)
                                .padding(8)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }
                .padding(14)

                // Bottom title block
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        if trip.isSample {
                            Text("SAMPLE")
                                .font(.system(size: 9, weight: .bold))
                                .padding(.horizontal, 6).padding(.vertical, 3)
                                .background(Color.orange.opacity(0.85), in: Capsule())
                                .foregroundStyle(.white)
                        }
                        if trip.cloudKitRecordName != nil {
                            Image(systemName: trip.isSharedByMe ? "person.2.fill" : "person.2")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.85))
                        }
                    }
                    HStack(spacing: 8) {
                        Text(trip.emoji).font(.system(size: 22))
                        Text(trip.name)
                            .font(.system(size: 28, weight: .bold))
                            .tracking(-0.6)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    Text(dateRangeText)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white.opacity(0.88))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
            }

            // Count strip
            let badges: [(String, String, Int)] = [
                ("airplane", "flights", count(of: .flight)),
                ("building.2.fill", "stays", count(of: .hotel)),
                ("fork.knife", "dining", count(of: .restaurant)),
                ("ticket", "plans", count(of: .activity))
            ]
            HStack(spacing: 0) {
                ForEach(Array(badges.enumerated()), id: \.offset) { _, badge in
                    VStack(spacing: 2) {
                        Image(systemName: badge.0)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(theme.ink2)
                        Text("\(badge.2)")
                            .font(.system(size: 15, weight: .semibold).monospacedDigit())
                            .foregroundStyle(theme.ink)
                        Text(badge.1)
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(theme.ink3)
                    }
                    .frame(maxWidth: .infinity)
                    if badge.0 != badges.last?.0 {
                        Divider().frame(height: 28)
                    }
                }
            }
            .padding(.vertical, 12)
            .background(theme.surface)
            .overlay(alignment: .top) {
                Rectangle().fill(theme.divider).frame(height: 0.5)
            }
        }
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 26))
        .contentShape(Rectangle())
        .shadow(color: .black.opacity(0.04), radius: 1, x: 0, y: 1)
        .shadow(color: .black.opacity(0.08), radius: 30, x: 0, y: 12)
        .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(Color.black.opacity(0.04), lineWidth: 0.5))
        .onChange(of: photoItem) { _, newItem in
            guard let newItem else { return }
            Task {
                guard let data = try? await newItem.loadTransferable(type: Data.self),
                      let image = UIImage(data: data),
                      let urlString = HeroPhotoService.save(image, for: trip.id) else { return }
                let imageData = HeroPhotoService.loadData(urlString)
                await MainActor.run {
                    trip.heroPhotoURL = urlString
                    trip.heroImageData = imageData
                    photoItem = nil
                }
            }
        }
    }

    private var dateRangeText: String {
        let fmt = DateIntervalFormatter()
        fmt.dateStyle = .medium; fmt.timeStyle = .none
        return fmt.string(from: trip.startDate, to: trip.endDate)
    }
}

// MARK: - Upcoming Hero Card (175pt)

struct UpcomingHeroCard: View {
    @Environment(\.theme) private var theme
    let trip: Trip

    @State private var photoItem: PhotosPickerItem?

    private var allItems: [ItineraryItem] { (trip.days ?? []).flatMap { $0.items ?? [] } }
    private func count(of type: ItemType) -> Int { allItems.filter { $0.type == type }.count }

    private var daysUntil: Int {
        Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()),
                                        to: Calendar.current.startOfDay(for: trip.startDate)).day ?? 0
    }

    private var countdownText: String {
        switch daysUntil {
        case 0:  return "Today"
        case 1:  return "Tomorrow"
        default: return "in \(daysUntil) days"
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .bottom) {
                TripHeroBackground(trip: trip, height: 175)

                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(0.20), location: 0),
                        .init(color: .clear, location: 0.30),
                        .init(color: .black.opacity(0.65), location: 1)
                    ],
                    startPoint: .top, endPoint: .bottom
                )

                // Top row pills
                VStack {
                    HStack(spacing: 8) {
                        Text(countdownText)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(theme.ink)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(theme.surface.opacity(0.92), in: Capsule())

                        Spacer()

                        if trip.isSample {
                            Text("SAMPLE")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.orange)
                                .padding(.horizontal, 8).padding(.vertical, 5)
                                .background(Color.orange.opacity(0.15), in: Capsule())
                        }
                        if trip.cloudKitRecordName != nil {
                            Image(systemName: trip.isSharedByMe ? "person.2.fill" : "person.2")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.9))
                        }

                        // Camera button
                        PhotosPicker(selection: $photoItem, matching: .images) {
                            Image(systemName: "camera.fill")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.white)
                                .padding(7)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }
                .padding(12)

                // Bottom title
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(trip.emoji).font(.system(size: 17))
                        Text(trip.name)
                            .font(.system(size: 22, weight: .bold))
                            .tracking(-0.4)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    Text(dateRangeText)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white.opacity(0.9))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 14)
                .padding(.bottom, 12)
            }

            // Count strip — always show all 4 stats
            let upcomingBadges: [(String, String, Int)] = [
                ("airplane",       "flights", count(of: .flight)),
                ("building.2.fill","stays",   count(of: .hotel)),
                ("fork.knife",     "dining",  count(of: .restaurant)),
                ("ticket",         "plans",   count(of: .activity))
            ]
            HStack(spacing: 0) {
                ForEach(Array(upcomingBadges.enumerated()), id: \.offset) { _, badge in
                    VStack(spacing: 2) {
                        Image(systemName: badge.0)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(theme.ink2)
                        Text("\(badge.2)")
                            .font(.system(size: 14, weight: .semibold).monospacedDigit())
                            .foregroundStyle(theme.ink)
                        Text(badge.1)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(theme.ink3)
                    }
                    .frame(maxWidth: .infinity)
                    if badge.0 != upcomingBadges.last?.0 {
                        Divider().frame(height: 24)
                    }
                }
            }
            .padding(.vertical, 10)
            .background(theme.surface)
            .overlay(alignment: .top) {
                Rectangle().fill(theme.divider).frame(height: 0.5)
            }
        }
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .contentShape(Rectangle())
        .shadow(color: .black.opacity(0.04), radius: 1, x: 0, y: 1)
        .shadow(color: .black.opacity(0.08), radius: 30, x: 0, y: 12)
        .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Color.black.opacity(0.04), lineWidth: 0.5))
        .onChange(of: photoItem) { _, newItem in
            guard let newItem else { return }
            Task {
                guard let data = try? await newItem.loadTransferable(type: Data.self),
                      let image = UIImage(data: data),
                      let urlString = HeroPhotoService.save(image, for: trip.id) else { return }
                let imageData = HeroPhotoService.loadData(urlString)
                await MainActor.run {
                    trip.heroPhotoURL = urlString
                    trip.heroImageData = imageData
                    photoItem = nil
                }
            }
        }
    }

    private var dateRangeText: String {
        let fmt = DateIntervalFormatter()
        fmt.dateStyle = .medium; fmt.timeStyle = .none
        return fmt.string(from: trip.startDate, to: trip.endDate)
    }
}

// MARK: - Past Trips List

struct PastTripsList: View {
    @Environment(\.theme) private var theme
    let trips: [Trip]
    let onDelete: (Trip) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(trips.enumerated()), id: \.element.id) { index, trip in
                NavigationLink { TripDetailView(trip: trip) } label: {
                    HStack(spacing: 12) {
                        // Thumbnail
                        ZStack {
                            TripHeroBackground(trip: trip, height: 56)
                                .frame(width: 56, height: 56)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            Text(trip.emoji).font(.system(size: 22))
                        }
                        .frame(width: 56, height: 56)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(trip.name)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(theme.ink)
                                .lineLimit(1)
                            Text(dateRangeText(trip))
                                .font(.subheadline)
                                .foregroundStyle(theme.ink3)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(theme.ink3)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button(role: .destructive) { onDelete(trip) } label: {
                        Label("Delete Trip", systemImage: "trash")
                    }
                }

                if index < trips.count - 1 {
                    Rectangle()
                        .fill(theme.divider)
                        .frame(height: 0.5)
                        .padding(.leading, 82)
                }
            }
        }
        .background(theme.surface, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color.black.opacity(0.04), lineWidth: 0.5))
        .shadow(color: .black.opacity(0.03), radius: 1, x: 0, y: 1)
    }

    private func dateRangeText(_ trip: Trip) -> String {
        let fmt = DateIntervalFormatter()
        fmt.dateStyle = .medium; fmt.timeStyle = .none
        return fmt.string(from: trip.startDate, to: trip.endDate)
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
        private var hasFired = false
        init(onPick: @escaping (URL) -> Void) { self.onPick = onPick }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard !hasFired, let url = urls.first else { return }
            hasFired = true; onPick(url)
        }
    }
}
