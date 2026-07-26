import SwiftUI
import SwiftData
import Photos

// MARK: - Sheet presentation token
//
// A fresh UUID is minted on every tap, so SwiftUI always treats it as a new
// presentation and never reuses or confuses a prior one. Trip + items are
// captured at tap-time, before any SwiftUI re-render can interfere.

private struct GallerySheetToken: Identifiable {
    let id   = UUID()
    let trip:  Trip
    let items: [ItineraryItem]
}

// MARK: - Gallery root

struct GalleryView: View {
    @Environment(\.theme) private var theme

    @Query(sort: \Trip.startDate, order: .reverse)
    private var allTrips: [Trip]

    // Single presentation token — one sheet on the whole view, not one per row.
    @State private var token: GallerySheetToken?

    private var grouped: [(trip: Trip, items: [ItineraryItem])] {
        allTrips.compactMap { trip in
            let allItems: [ItineraryItem] = (trip.days ?? []).flatMap { $0.items ?? [] }
            let photoItems = allItems
                .filter { $0.typeRaw == "journal" && $0.details["photoFilename"] != nil }
                .sorted { $0.createdAt > $1.createdAt }
            guard !photoItems.isEmpty else { return nil }
            return (trip: trip, items: photoItems)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                theme.bg.ignoresSafeArea()

                if grouped.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        VStack(spacing: 0) {
                            HStack {
                                Text("Gallery")
                                    .font(.system(size: 34, weight: .bold))
                                    .foregroundStyle(theme.ink)
                                Spacer()
                            }
                            .padding(.horizontal, 16)
                            .padding(.top, 20)
                            .padding(.bottom, 16)

                            ForEach(grouped, id: \.trip.persistentModelID) { group in
                                GalleryTripButton(trip: group.trip, items: group.items) { t, its in
                                    // Mint a new token with a fresh UUID every tap.
                                    token = GallerySheetToken(trip: t, items: its)
                                }
                            }

                            Spacer(minLength: 40)
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            // ONE sheet for the entire Gallery, keyed on a throw-away UUID.
            .sheet(item: $token) { tok in
                NavigationStack {
                    TripPhotoGrid(trip: tok.trip, items: tok.items)
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 18)
                    .fill(theme.surfaceAlt)
                    .frame(width: 72, height: 72)
                Image(systemName: "photo.stack")
                    .font(.system(size: 30, weight: .medium))
                    .foregroundStyle(theme.ink3)
            }
            VStack(spacing: 6) {
                Text("No photos yet")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(theme.ink)
                Text("Add a Photo entry to a trip day\nand it'll appear here.")
                    .font(.system(size: 14))
                    .foregroundStyle(theme.ink2)
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)
            }
        }
    }
}

// MARK: - Gallery trip button

/// Pure display + callback — no @State, no sheet. Identity is stable because
/// `trip` and `items` are stored `let` properties; `onTap` fires with both
/// so the parent can create a fresh presentation token.
struct GalleryTripButton: View {
    let trip:   Trip
    let items:  [ItineraryItem]
    let onTap: (Trip, [ItineraryItem]) -> Void

    var body: some View {
        Button {
            onTap(trip, items)
        } label: {
            TripPhotoRow(trip: trip, items: items)
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Trip photo row (140pt hero card)

struct TripPhotoRow: View {
    @Environment(\.theme) private var theme
    let trip: Trip
    let items: [ItineraryItem]

    @State private var heroImage: UIImage?

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Group {
                if let img = heroImage {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                } else {
                    LinearGradient(
                        colors: DestinationGradient.colors(for: trip.destination),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 140)
            .clipped()

            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0.35),
                    .init(color: .black.opacity(0.58), location: 1.0),
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 2) {
                Text("\(trip.emoji) \(trip.name)")
                    .font(.system(size: 18, weight: .bold))
                    .tracking(-0.3)
                    .foregroundStyle(.white)
                Text("\(items.count) photo\(items.count == 1 ? "" : "s")")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.85))
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 12)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 140)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .contentShape(Rectangle())
        .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
        .task {
            guard heroImage == nil,
                  let filename = items.first?.details["photoFilename"] else { return }
            heroImage = PhotoStore.load(filename)
        }
    }
}

// MARK: - Trip photo grid

struct TripPhotoGrid: View {
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss

    /// Passed directly — no UUID lookup required, no @Query needed here.
    let trip: Trip
    let items: [ItineraryItem]

    @State private var selectedItem: ItineraryItem?

    private let columns = [
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2),
    ]

    var body: some View {
        ZStack {
            theme.bg.ignoresSafeArea()

            ScrollView {
                LazyVGrid(columns: columns, spacing: 2) {
                    ForEach(items) { item in
                        GalleryThumb(item: item)
                            .onTapGesture { selectedItem = item }
                    }
                }
            }
        }
        .navigationTitle("\(trip.emoji) \(trip.name)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(theme.ink)
                }
            }
        }
        .sheet(item: $selectedItem) { item in
            GalleryDetailView(item: item)
        }
    }
}

// MARK: - Grid thumbnail

struct GalleryThumb: View {
    let item: ItineraryItem
    @State private var image: UIImage?

    var body: some View {
        GeometryReader { geo in
            Group {
                if let img = image {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.width)
                        .clipped()
                } else {
                    Rectangle()
                        .fill(Color.secondary.opacity(0.12))
                        .frame(width: geo.size.width, height: geo.size.width)
                        .overlay(
                            Image(systemName: "photo")
                                .foregroundStyle(Color.secondary.opacity(0.4))
                        )
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .task(id: item.id) {
            guard let filename = item.details["photoFilename"], !filename.isEmpty else { return }
            let data = await Task.detached(priority: .userInitiated) {
                PhotoStore.loadData(filename)
            }.value
            if let d = data { image = UIImage(data: d) }
        }
    }
}

// MARK: - Full-screen detail

struct GalleryDetailView: View {
    @Environment(\.theme) private var theme
    let item: ItineraryItem
    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage?
    @State private var showingLightbox  = false
    @State private var showingPostcard  = false
    @State private var savedBadge       = false   // brief "Saved ✓" confirmation

    private var displayDate: String {
        if let t = item.time {
            return t.formatted(.dateTime.weekday(.wide).month(.wide).day().year().hour().minute())
        } else if let d = item.day?.date {
            return d.formatted(.dateTime.weekday(.wide).month(.wide).day().year())
        }
        return ""
    }

    private var tripLabel: String {
        guard let trip = item.day?.trip else { return "" }
        return "\(trip.emoji)  \(trip.name)"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                theme.bg.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if let img = image {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFit()
                                .frame(maxWidth: .infinity)
                                .onTapGesture { showingLightbox = true }
                                .overlay(alignment: .bottomTrailing) {
                                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .padding(6)
                                        .background(Color.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 7))
                                        .padding(10)
                                        .allowsHitTesting(false)
                                }
                                .overlay(alignment: .center) {
                                    if savedBadge {
                                        Label("Saved", systemImage: "checkmark.circle.fill")
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 10)
                                            .background(.black.opacity(0.6), in: Capsule())
                                            .transition(.opacity.combined(with: .scale(scale: 0.85)))
                                    }
                                }
                                .animation(.easeInOut(duration: 0.2), value: savedBadge)
                        }

                        VStack(alignment: .leading, spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                if !tripLabel.isEmpty {
                                    Text(tripLabel)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(theme.ink2)
                                }
                                if !displayDate.isEmpty {
                                    Text(displayDate)
                                        .font(.system(size: 12))
                                        .foregroundStyle(theme.ink3)
                                }
                            }

                            if !item.title.isEmpty {
                                Text(item.title)
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(theme.ink)
                            }

                            if let content = item.details["content"], !content.isEmpty {
                                Text(content)
                                    .font(.system(size: 15))
                                    .foregroundStyle(theme.ink)
                                    .lineSpacing(3)
                            }

                            // Send Postcard button — only shown when a photo is attached
                            if item.details["photoFilename"] != nil {
                                Button {
                                    showingPostcard = true
                                } label: {
                                    Label("Send Postcard", systemImage: "envelope.fill")
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 13)
                                        .background(theme.accent, in: RoundedRectangle(cornerRadius: 14))
                                }
                                .buttonStyle(.plain)
                                .padding(.top, 4)
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .navigationTitle(item.title.isEmpty ? "Photo" : item.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        saveToPhotos()
                    } label: {
                        Image(systemName: "square.and.arrow.down")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .foregroundStyle(theme.accent)
                    .disabled(image == nil)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(theme.accent)
                }
            }
            .sheet(isPresented: $showingPostcard) {
                PostcardComposerView(item: item)
            }
            .task(id: item.id) {
                guard let filename = item.details["photoFilename"], !filename.isEmpty else { return }
                let data = await Task.detached(priority: .userInitiated) {
                    PhotoStore.loadData(filename)
                }.value
                if let d = data { image = UIImage(data: d) }
            }
            .fullScreenCover(isPresented: $showingLightbox) {
                PhotoLightboxView(image: image, title: item.title)
            }
        }
    }

    // MARK: - Save to Camera Roll

    private func saveToPhotos() {
        guard let img = image else { return }
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else { return }
            PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: img)
            } completionHandler: { success, _ in
                guard success else { return }
                DispatchQueue.main.async {
                    withAnimation { savedBadge = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                        withAnimation { savedBadge = false }
                    }
                }
            }
        }
    }
}
