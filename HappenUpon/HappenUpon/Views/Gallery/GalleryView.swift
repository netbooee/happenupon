import SwiftUI
import SwiftData

// MARK: - Gallery root

struct GalleryView: View {
    @Query(filter: #Predicate<ItineraryItem> { $0.typeRaw == "journal" },
           sort: \ItineraryItem.createdAt, order: .reverse)
    private var journalItems: [ItineraryItem]

    @State private var selectedItem: ItineraryItem?

    private let columns = [GridItem(.flexible(), spacing: 2),
                           GridItem(.flexible(), spacing: 2),
                           GridItem(.flexible(), spacing: 2)]

    /// Items that actually have a photo, grouped by trip (newest trip first).
    private var grouped: [(trip: Trip, items: [ItineraryItem])] {
        var dict: [UUID: (trip: Trip, items: [ItineraryItem])] = [:]
        for item in journalItems {
            guard let trip = item.day?.trip,
                  item.details["photoFilename"] != nil else { continue }
            if dict[trip.id] == nil {
                dict[trip.id] = (trip: trip, items: [])
            }
            dict[trip.id]!.items.append(item)
        }
        return dict.values.sorted { $0.trip.startDate > $1.trip.startDate }
    }

    var body: some View {
        NavigationStack {
            Group {
                if grouped.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 0, pinnedViews: .sectionHeaders) {
                            ForEach(grouped, id: \.trip.id) { group in
                                Section {
                                    LazyVGrid(columns: columns, spacing: 2) {
                                        ForEach(group.items) { item in
                                            GalleryThumb(item: item)
                                                .onTapGesture { selectedItem = item }
                                        }
                                    }
                                    .padding(.bottom, 4)
                                } header: {
                                    Text("\(group.trip.emoji)  \(group.trip.name)")
                                        .font(.subheadline.weight(.semibold))
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 10)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(.regularMaterial)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Gallery")
            .sheet(item: $selectedItem) { item in
                GalleryDetailView(item: item)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)
            Text("No photos yet")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text("Add a Journal entry with a photo\nand it'll appear here.")
                .font(.subheadline)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
                                .foregroundStyle(.tertiary)
                        )
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .task {
            if let filename = item.details["photoFilename"] {
                image = PhotoStore.load(filename)
            }
        }
    }
}

// MARK: - Full-screen detail

struct GalleryDetailView: View {
    let item: ItineraryItem
    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage?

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
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Photo
                    if let img = image {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        // Trip + date
                        VStack(alignment: .leading, spacing: 4) {
                            if !tripLabel.isEmpty {
                                Text(tripLabel)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                            if !displayDate.isEmpty {
                                Text(displayDate)
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }
                        }

                        // Title
                        if !item.title.isEmpty {
                            Text(item.title)
                                .font(.title3.weight(.semibold))
                        }

                        // Journal body
                        if let content = item.details["content"], !content.isEmpty {
                            Text(content)
                                .font(.body)
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle(item.title.isEmpty ? "Journal" : item.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task {
                if let filename = item.details["photoFilename"] {
                    image = PhotoStore.load(filename)
                }
            }
        }
    }
}
