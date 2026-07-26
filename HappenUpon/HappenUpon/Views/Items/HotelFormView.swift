import SwiftUI
import SwiftData
import MapKit

struct HotelFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.theme)        private var theme

    let day:    TripDay
    let onSave: () -> Void
    var editingItem: ItineraryItem? = nil

    // MARK: - State

    @State private var hotelName:    String
    @State private var hasTime:      Bool
    @State private var checkInTime:  Date          // time-of-day component only

    @State private var checkInDate:  Date
    @State private var checkOutDate: Date

    @State private var address:       String
    @State private var locationName:  String        // e.g. "Park Hyatt Tokyo"
    @State private var locationSubtitle: String     // e.g. "Shinjuku"
    @State private var latitude:      Double
    @State private var longitude:     Double

    @State private var confirmation:  String
    @State private var notes:         String

    @State private var showingSearch       = false
    @State private var showingDeleteConfirm = false

    // MARK: - Init

    init(day: TripDay, onSave: @escaping () -> Void, editingItem: ItineraryItem? = nil) {
        self.day         = day
        self.onSave      = onSave
        self.editingItem = editingItem

        let defaultCheckIn  = day.date
        let defaultCheckOut = Calendar.current.date(byAdding: .day, value: 1, to: day.date) ?? day.date
        let defaultTime     = Calendar.current.date(bySettingHour: 15, minute: 0, second: 0,
                                                    of: day.date) ?? day.date

        if let item = editingItem {
            _hotelName   = State(initialValue: item.title)
            _hasTime     = State(initialValue: item.time != nil)
            _checkInTime = State(initialValue: item.time ?? defaultTime)

            // Restore check-in date (try ISO key first, fall back to item.time date component)
            let isoFmt = ISO8601DateFormatter()
            isoFmt.formatOptions = [.withFullDate]
            let cin  = item.details["checkIn"].flatMap  { isoFmt.date(from: $0) } ?? item.time ?? defaultCheckIn
            let cout = item.details["checkOut"].flatMap { isoFmt.date(from: $0) } ?? defaultCheckOut
            _checkInDate  = State(initialValue: cin)
            _checkOutDate = State(initialValue: cout)

            _address          = State(initialValue: item.details["address"]          ?? "")
            _locationName     = State(initialValue: item.details["locationName"]     ?? item.title)
            _locationSubtitle = State(initialValue: item.details["locationSubtitle"] ?? "")
            _latitude         = State(initialValue: Double(item.details["latitude"]  ?? "") ?? 0)
            _longitude        = State(initialValue: Double(item.details["longitude"] ?? "") ?? 0)
            _confirmation     = State(initialValue: item.confirmationNumber ?? "")
            _notes            = State(initialValue: item.notes ?? "")
        } else {
            _hotelName        = State(initialValue: "")
            _hasTime          = State(initialValue: false)
            _checkInTime      = State(initialValue: defaultTime)
            _checkInDate      = State(initialValue: defaultCheckIn)
            _checkOutDate     = State(initialValue: defaultCheckOut)
            _address          = State(initialValue: "")
            _locationName     = State(initialValue: "")
            _locationSubtitle = State(initialValue: "")
            _latitude         = State(initialValue: 0)
            _longitude        = State(initialValue: 0)
            _confirmation     = State(initialValue: "")
            _notes            = State(initialValue: "")
        }
    }

    // MARK: - Computed

    private var isEditing: Bool { editingItem != nil }

    private var isValid: Bool {
        !hotelName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private var nights: Int {
        max(0, Calendar.current.dateComponents([.day], from: checkInDate, to: checkOutDate).day ?? 0)
    }

    private var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    private var hasLocation: Bool { MapPreviewCard.isValid(coordinate) }

    // MARK: - Body

    var body: some View {
        ZStack {
            theme.bg.ignoresSafeArea()

            VStack(spacing: 0) {
                headerBar

                ScrollView {
                    VStack(spacing: 0) {
                        // Top card: hotel name + time toggle
                        topCard
                            .padding(.top, 16)

                        // Map preview (only when a location is set)
                        if hasLocation {
                            MapPreviewCard(
                                coordinate: coordinate,
                                name: locationName.isEmpty ? hotelName : locationName,
                                subtitle: locationSubtitle
                            )
                            .padding(.top, 12)
                        }

                        // Stay details section
                        sectionEyebrow("STAY DETAILS").padding(.top, 20)
                        stayDetailsCard

                        // Confirmation section
                        sectionEyebrow("CONFIRMATION").padding(.top, 20)
                        confirmationCard

                        // Notes section
                        sectionEyebrow("NOTES").padding(.top, 20)
                        notesCard

                        // Delete
                        deleteSection
                            .padding(.bottom, 48)
                    }
                }
            }
        }
        .presentationDragIndicator(.visible)
        .confirmationDialog("Delete this hotel?", isPresented: $showingDeleteConfirm,
                            titleVisibility: .visible) {
            Button("Delete Hotel", role: .destructive) { deleteItem() }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This cannot be undone.")
        }
        .sheet(isPresented: $showingSearch) {
            PlaceSearchSheet(prompt: "Search hotel or address") { result in
                address          = result.address
                locationName     = result.name
                locationSubtitle = firstComponent(of: result.address)
                latitude         = result.coordinate.latitude
                longitude        = result.coordinate.longitude
                // Auto-fill hotel name if still empty
                if hotelName.trimmingCharacters(in: .whitespaces).isEmpty {
                    hotelName = result.name
                }
            }
        }
    }

    // MARK: - Header Bar

    private var headerBar: some View {
        ZStack {
            Text(isEditing ? "Edit Hotel" : "Add Hotel")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(theme.ink)

            HStack {
                Button("Cancel") { onSave() }
                    .font(.system(size: 16))
                    .foregroundStyle(theme.accent)
                Spacer()
                Button { save() } label: {
                    Text("Save")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 7)
                        .background(theme.accent.opacity(isValid ? 1 : 0.4), in: Capsule())
                }
                .disabled(!isValid)
            }
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 14)
        .background(theme.bg)
        .overlay(alignment: .bottom) { Divider() }
    }

    // MARK: - Top Card

    private var topCard: some View {
        VStack(spacing: 0) {
            // Hotel name row
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(ItemType.hotel.tint.bg)
                        .frame(width: 36, height: 36)
                    Image(systemName: "building.2.fill")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(ItemType.hotel.tint.fg)
                }
                TextField("Hotel name", text: $hotelName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(theme.ink)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)

            Divider().padding(.leading, 14)

            // Check-in time toggle
            HStack {
                Text("Set check-in time")
                    .font(.system(size: 16))
                    .foregroundStyle(theme.ink)
                Spacer()
                Toggle("", isOn: $hasTime)
                    .labelsHidden()
                    .tint(theme.accent)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)

            if hasTime {
                Divider().padding(.leading, 14)
                DatePicker("Check-in", selection: $checkInTime, displayedComponents: .hourAndMinute)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
            }
        }
        .formCard()
    }

    // MARK: - Stay Details Card

    private var stayDetailsCard: some View {
        VStack(spacing: 0) {
            // Search row
            Button { showingSearch = true } label: {
                HStack(spacing: 10) {
                    Image(systemName: "map")
                        .font(.system(size: 14))
                        .foregroundStyle(theme.accent)
                    Text("Search hotel address")
                        .font(.system(size: 15))
                        .foregroundStyle(theme.accent)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
            }
            .buttonStyle(.plain)

            if !address.isEmpty {
                Divider().padding(.leading, 14)

                VStack(alignment: .leading, spacing: 3) {
                    Text("ADDRESS")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(theme.ink3)
                    Text(address)
                        .font(.system(size: 15))
                        .foregroundStyle(theme.ink)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
            }

            Divider().padding(.leading, 14)

            DatePicker("Check-in", selection: $checkInDate,
                       displayedComponents: .date)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .onChange(of: checkInDate) { _, newIn in
                    if checkOutDate <= newIn {
                        checkOutDate = Calendar.current.date(byAdding: .day, value: 1, to: newIn) ?? newIn
                    }
                }

            Divider().padding(.leading, 14)

            DatePicker("Check-out", selection: $checkOutDate,
                       in: checkInDate...,
                       displayedComponents: .date)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)

            Divider().padding(.leading, 14)

            // Nights (calculated, read-only)
            HStack {
                Text("Nights")
                    .font(.system(size: 16))
                    .foregroundStyle(theme.ink)
                Spacer()
                Text("\(nights)")
                    .font(.system(size: 15, weight: .medium).monospacedDigit())
                    .foregroundStyle(theme.ink2)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(theme.surfaceAlt, in: Capsule())
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
        }
        .formCard()
    }

    // MARK: - Confirmation Card

    private var confirmationCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("CONFIRMATION #")
                .font(.system(size: 10, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(theme.ink3)
                .padding(.top, 2)
            TextField("e.g. PHT-88321", text: $confirmation)
                .font(.system(size: 15))
                .foregroundStyle(theme.ink)
                .autocorrectionDisabled()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .formCard()
    }

    // MARK: - Notes Card

    private var notesCard: some View {
        TextField("Early check-in, room preferences, notes…",
                  text: $notes, axis: .vertical)
            .font(.system(size: 15))
            .foregroundStyle(theme.ink)
            .lineLimit(4...10)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .formCard()
    }

    // MARK: - Section eyebrow

    private func sectionEyebrow(_ text: String) -> some View {
        HStack {
            Text(text)
                .font(.system(size: 11, weight: .bold))
                .tracking(1.2)
                .foregroundStyle(theme.ink3)
            Spacer()
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 6)
    }

    // MARK: - Helpers

    /// Extracts the first comma-separated component from an address string
    /// to use as a neighbourhood / city subtitle on the map.
    private func firstComponent(of address: String) -> String {
        address.components(separatedBy: ",").first?.trimmingCharacters(in: .whitespaces) ?? ""
    }

    // MARK: - Delete

    @ViewBuilder
    private var deleteSection: some View {
        if isEditing {
            Button { showingDeleteConfirm = true } label: {
                HStack(spacing: 8) {
                    Image(systemName: "trash")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Delete Hotel")
                        .font(.system(size: 15, weight: .semibold))
                }
                .foregroundStyle(.red)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(Color.red.opacity(0.15), lineWidth: 1))
            }
            .padding(.horizontal, 18)
            .padding(.top, 24)
        }
    }

    private func deleteItem() {
        guard let item = editingItem else { return }
        modelContext.delete(item)
        onSave()
    }

    // MARK: - Save

    private func save() {
        let trimmed = hotelName.trimmingCharacters(in: .whitespaces)

        let item: ItineraryItem
        if let existing = editingItem {
            item = existing
        } else {
            let newItem = ItineraryItem(type: .hotel, title: trimmed, time: nil)
            newItem.day = day
            day.items = (day.items ?? []) + [newItem]
            modelContext.insert(newItem)
            item = newItem
        }

        item.title = trimmed

        // Combine check-in date + time for timeline positioning
        if hasTime {
            let cal = Calendar.current
            let h   = cal.component(.hour,   from: checkInTime)
            let m   = cal.component(.minute, from: checkInTime)
            item.time = cal.date(bySettingHour: h, minute: m, second: 0, of: checkInDate)
        } else {
            item.time = nil
        }

        // ISO dates for restoring form on edit
        let isoFmt = ISO8601DateFormatter()
        isoFmt.formatOptions = [.withFullDate]
        item.details["checkIn"]  = isoFmt.string(from: checkInDate)
        item.details["checkOut"] = isoFmt.string(from: checkOutDate)

        // Human-readable dates for timeline row display
        let displayFmt = DateFormatter()
        displayFmt.dateStyle = .medium
        displayFmt.timeStyle = .none
        item.details["checkInDate"]  = displayFmt.string(from: checkInDate)
        item.details["checkOutDate"] = displayFmt.string(from: checkOutDate)
        item.details["nights"]       = "\(nights)"

        // Location
        item.details["address"]          = address
        item.details["locationName"]     = locationName
        item.details["locationSubtitle"] = locationSubtitle
        if latitude  != 0 { item.details["latitude"]  = "\(latitude)" }
        if longitude != 0 { item.details["longitude"] = "\(longitude)" }

        item.confirmationNumber = confirmation.isEmpty ? nil : confirmation
        item.notes              = notes.isEmpty        ? nil : notes

        onSave()
    }
}
