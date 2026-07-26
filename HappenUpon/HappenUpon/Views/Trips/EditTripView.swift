import SwiftUI
import SwiftData
import PhotosUI

struct EditTripView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme

    let trip: Trip
    /// Called after the delete alert is confirmed — lets TripDetailView pop itself
    /// before the trip is removed from the model context.
    var onDelete: (() -> Void)? = nil

    @State private var name: String
    @State private var destination: String
    @State private var emoji: String
    @State private var startDate: Date
    @State private var endDate: Date
    @State private var showingEmojiPicker = false
    @State private var photoItem: PhotosPickerItem?
    @State private var heroImage: UIImage?
    @State private var showingDeleteAlert    = false
    @State private var showingDateShrinkAlert = false
    @State private var droppedItemCount       = 0

    init(trip: Trip, onDelete: (() -> Void)? = nil) {
        self.trip     = trip
        self.onDelete = onDelete
        _name        = State(initialValue: trip.name)
        _destination = State(initialValue: trip.destination)
        _emoji       = State(initialValue: trip.emoji)
        _startDate   = State(initialValue: trip.startDate)
        _endDate     = State(initialValue: trip.endDate)
    }

    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        !destination.trimmingCharacters(in: .whitespaces).isEmpty &&
        endDate >= startDate
    }

    var body: some View {
        NavigationStack {
            Form {
                // Hero photo section
                Section("Cover Photo") {
                    ZStack(alignment: .bottomTrailing) {
                        // Preview
                        Group {
                            if let heroImage {
                                Image(uiImage: heroImage)
                                    .resizable()
                                    .scaledToFill()
                            } else if !trip.heroPhotoURL.isEmpty,
                                      let url = URL(string: trip.heroPhotoURL),
                                      url.isFileURL,
                                      let img = UIImage(contentsOfFile: url.path) {
                                Image(uiImage: img)
                                    .resizable()
                                    .scaledToFill()
                            } else {
                                LinearGradient(
                                    colors: DestinationGradient.colors(
                                        for: destination.isEmpty ? name : destination),
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 160)
                        .clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                        // Camera button overlay
                        PhotosPicker(selection: $photoItem, matching: .images) {
                            HStack(spacing: 6) {
                                Image(systemName: "camera.fill")
                                    .font(.system(size: 13, weight: .semibold))
                                Text("Change Photo")
                                    .font(.system(size: 13, weight: .semibold))
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(.ultraThinMaterial, in: Capsule())
                        }
                        .padding(10)

                        // Remove button (only if photo is set)
                        if heroImage != nil || !trip.heroPhotoURL.isEmpty {
                            VStack {
                                HStack {
                                    Button {
                                        heroImage = nil
                                        trip.heroPhotoURL = ""
                                        trip.heroImageData = nil
                                        HeroPhotoService.delete(for: trip.id)
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.system(size: 22))
                                            .foregroundStyle(.white)
                                            .shadow(radius: 2)
                                    }
                                    .padding(8)
                                    Spacer()
                                }
                                Spacer()
                            }
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                    .listRowBackground(Color.clear)
                }

                Section("Trip Details") {
                    HStack(spacing: 12) {
                        Button { showingEmojiPicker = true } label: {
                            Text(emoji)
                                .font(.title)
                                .frame(width: 44, height: 44)
                                .background(theme.surfaceAlt, in: RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                        TextField("Trip name", text: $name)
                    }
                    TextField("Destination", text: $destination)
                }

                Section("Dates") {
                    DatePicker("Departs", selection: $startDate, displayedComponents: .date)
                    DatePicker("Returns", selection: $endDate, in: startDate..., displayedComponents: .date)
                }

                Section {
                    let nights = Calendar.current.dateComponents([.day], from: startDate, to: endDate).day ?? 0
                    Text("\(nights) night\(nights == 1 ? "" : "s")")
                        .foregroundStyle(theme.ink2)
                }

                Section {
                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        HStack {
                            Spacer()
                            Label("Delete Trip", systemImage: "trash")
                                .font(.system(size: 16, weight: .medium))
                            Spacer()
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(theme.bg)
            .navigationTitle("Edit Trip")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(!isValid)
                        .fontWeight(.semibold)
                }
            }
            .sheet(isPresented: $showingEmojiPicker) {
                TripEmojiPicker(selected: $emoji)
            }
            .onChange(of: photoItem) { _, newItem in
                Task {
                    guard let newItem,
                          let data = try? await newItem.loadTransferable(type: Data.self),
                          let image = UIImage(data: data) else { return }
                    await MainActor.run { heroImage = image }
                }
            }
            .alert("Delete \"\(trip.name)\"?", isPresented: $showingDeleteAlert) {
                Button("Delete", role: .destructive) { deleteTrip() }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This will permanently remove the trip and all its days and items.")
            }
            .alert("Shorten trip?", isPresented: $showingDateShrinkAlert) {
                Button("Remove \(droppedItemCount) item\(droppedItemCount == 1 ? "" : "s")", role: .destructive) {
                    let cal        = Calendar.current
                    let oldStart   = cal.startOfDay(for: trip.startDate)
                    let oldEnd     = cal.startOfDay(for: trip.endDate)
                    let newStart   = cal.startOfDay(for: startDate)
                    let newEnd     = cal.startOfDay(for: endDate)
                    let deltaDays  = cal.dateComponents([.day], from: oldStart, to: newStart).day ?? 0
                    let shiftedEnd = cal.date(byAdding: .day, value: deltaDays, to: oldEnd) ?? oldEnd
                    applyDateChange(deltaDays: deltaDays, newEnd: newEnd, shiftedEnd: shiftedEnd)
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("The new end date is earlier than the current schedule. \(droppedItemCount) item\(droppedItemCount == 1 ? "" : "s") on the dropped days will be permanently removed.")
            }
        }
    }

    // MARK: - Save

    private func save() {
        let cal      = Calendar.current
        let oldStart = cal.startOfDay(for: trip.startDate)
        let oldEnd   = cal.startOfDay(for: trip.endDate)
        let newStart = cal.startOfDay(for: startDate)
        let newEnd   = cal.startOfDay(for: endDate)

        // How many days does the start shift?
        let deltaDays = cal.dateComponents([.day], from: oldStart, to: newStart).day ?? 0

        // Where will the last existing day land after the shift?
        let shiftedEnd = cal.date(byAdding: .day, value: deltaDays, to: oldEnd) ?? oldEnd

        // If the new end is before the shifted end, some days will be dropped.
        // Warn the user only if those days actually contain items.
        if newEnd < shiftedEnd {
            let itemsAtRisk = (trip.days ?? []).filter { day in
                let shiftedDate = cal.date(byAdding: .day, value: deltaDays,
                                           to: cal.startOfDay(for: day.date)) ?? day.date
                return shiftedDate > newEnd
            }.flatMap { $0.items ?? [] }.count

            if itemsAtRisk > 0 {
                droppedItemCount = itemsAtRisk
                showingDateShrinkAlert = true
                return   // wait for confirmation before proceeding
            }
        }

        applyDateChange(deltaDays: deltaDays, newEnd: newEnd, shiftedEnd: shiftedEnd)
    }

    /// Shifts all existing days by `deltaDays`, trims/grows the range to `newEnd`,
    /// then saves the trip metadata and hero photo.
    private func applyDateChange(deltaDays: Int, newEnd: Date, shiftedEnd: Date) {
        let cal = Calendar.current

        // 1. Shift every existing day's date
        if deltaDays != 0 {
            for day in (trip.days ?? []) {
                if let shifted = cal.date(byAdding: .day, value: deltaDays, to: day.date) {
                    day.date = shifted
                }
            }
        }

        // 2. Drop days that now fall after the new end date
        let daysToRemove = (trip.days ?? []).filter { cal.startOfDay(for: $0.date) > newEnd }
        for day in daysToRemove {
            trip.days?.removeAll { $0.id == day.id }
            modelContext.delete(day)
        }

        // 3. Add new days if the range grew beyond the old (shifted) end
        if newEnd > shiftedEnd {
            var date = cal.date(byAdding: .day, value: 1, to: shiftedEnd) ?? shiftedEnd
            while date <= newEnd {
                let day = TripDay(date: date)
                trip.days = (trip.days ?? []) + [day]
                modelContext.insert(day)
                guard let next = cal.date(byAdding: .day, value: 1, to: date) else { break }
                date = next
            }
        }

        // 4. Persist trip metadata
        trip.name        = name.trimmingCharacters(in: .whitespaces)
        trip.destination = destination.trimmingCharacters(in: .whitespaces)
        trip.emoji       = emoji
        trip.startDate   = startDate
        trip.endDate     = endDate

        if let heroImage,
           let urlString = HeroPhotoService.save(heroImage, for: trip.id) {
            trip.heroPhotoURL = urlString
            trip.heroImageData = HeroPhotoService.loadData(urlString)
        }

        dismiss()
    }

    private func deleteTrip() {
        let tripID = trip.id
        dismiss()
        onDelete?()
        HeroPhotoService.delete(for: tripID)
    }
}
