import SwiftUI
import SwiftData
import PhotosUI
import MapKit

struct ItemFormView: View {
    let type: ItemType
    let day: TripDay
    let onSave: () -> Void
    let editingItem: ItineraryItem?

    @Environment(\.modelContext) private var modelContext
    @Environment(\.theme) private var theme
    @EnvironmentObject private var notifService: NotificationService

    // Common
    @State private var title = ""
    @State private var hasTime = true
    @State private var time: Date
    @State private var confirmationNumber = ""
    @State private var notes = ""

    // Flight
    @State private var airline = ""
    @State private var flightNumber = ""
    @State private var origin = ""
    @State private var flightDestination = ""
    @State private var seat = ""
    @State private var terminal = ""

    // Hotel
    @State private var hotelAddress = ""
    @State private var checkOut: Date

    // Car
    @State private var carCompany = ""
    @State private var pickupLocation = ""
    @State private var dropoffLocation = ""

    // Restaurant
    @State private var restaurantAddress = ""
    @State private var partySize = ""

    // Activity
    @State private var activityLocation = ""
    @State private var duration = ""

    // Transport
    @State private var transportType = "Taxi"
    @State private var fromLocation = ""
    @State private var toLocation = ""

    // Cruise
    @State private var cruiseLine = ""
    @State private var shipName = ""
    @State private var port = ""
    @State private var cabin = ""

    // Note
    @State private var noteContent = ""

    // Place
    @State private var placeAddress = ""

    // Reminder (per-item notification toggle)
    @State private var reminderEnabled: Bool

    // Journal / Photo
    @State private var journalBody = ""
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var journalImage: UIImage?
    @State private var journalImageData: Data?       // kept in sync with journalImage; used in save() to avoid race
    @State private var existingPhotoFilename: String?

    // Place search — enum avoids stale-closure issues with @State
    @State private var activeSearch: SearchTarget?

    init(type: ItemType, day: TripDay, onSave: @escaping () -> Void, editingItem: ItineraryItem? = nil) {
        self.type = type
        self.day = day
        self.onSave = onSave
        self.editingItem = editingItem

        let noon = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: day.date) ?? day.date
        let nextDay = Calendar.current.date(byAdding: .day, value: 1, to: day.date) ?? day.date

        if let item = editingItem {
            self._time = State(initialValue: item.time ?? noon)
            self._hasTime = State(initialValue: item.time != nil)
            self._title = State(initialValue: item.title)
            self._confirmationNumber = State(initialValue: item.confirmationNumber ?? "")
            self._notes = State(initialValue: item.notes ?? "")

            // Type-specific pre-population
            self._airline = State(initialValue: item.details["airline"] ?? "")
            self._flightNumber = State(initialValue: item.details["flightNumber"] ?? "")
            self._origin = State(initialValue: item.details["origin"] ?? "")
            self._flightDestination = State(initialValue: item.details["destination"] ?? "")
            self._seat = State(initialValue: item.details["seat"] ?? "")
            self._terminal = State(initialValue: item.details["terminal"] ?? "")
            self._hotelAddress = State(initialValue: item.details["address"] ?? "")
            self._carCompany = State(initialValue: item.details["company"] ?? "")
            self._pickupLocation = State(initialValue: item.details["pickupLocation"] ?? "")
            self._dropoffLocation = State(initialValue: item.details["dropoffLocation"] ?? "")
            self._restaurantAddress = State(initialValue: item.details["address"] ?? "")
            self._partySize = State(initialValue: item.details["partySize"] ?? "")
            self._activityLocation = State(initialValue: item.details["location"] ?? "")
            self._duration = State(initialValue: item.details["duration"] ?? "")
            self._transportType = State(initialValue: item.details["transportType"] ?? "Taxi")
            self._fromLocation = State(initialValue: item.details["from"] ?? "")
            self._toLocation = State(initialValue: item.details["to"] ?? "")
            self._cruiseLine = State(initialValue: item.details["cruiseLine"] ?? "")
            self._shipName = State(initialValue: item.details["shipName"] ?? "")
            self._port = State(initialValue: item.details["port"] ?? "")
            self._cabin = State(initialValue: item.details["cabin"] ?? "")
            self._noteContent = State(initialValue: item.details["content"] ?? "")
            self._placeAddress = State(initialValue: item.details["address"] ?? "")
            self._journalBody = State(initialValue: item.details["content"] ?? "")
            self._existingPhotoFilename = State(initialValue: item.details["photoFilename"])

            let parsedCheckOut = item.details["checkOut"].flatMap { ISO8601DateFormatter().date(from: $0) } ?? nextDay
            self._checkOut = State(initialValue: parsedCheckOut)
            self._reminderEnabled = State(initialValue: !NotificationService.shared.isMuted(item))
        } else {
            self._time = State(initialValue: noon)
            self._hasTime = State(initialValue: true)
            self._checkOut = State(initialValue: nextDay)
            self._reminderEnabled = State(initialValue: true)
        }
    }

    private var isValid: Bool {
        switch type {
        case .note:    return !noteContent.trimmingCharacters(in: .whitespaces).isEmpty || !title.trimmingCharacters(in: .whitespaces).isEmpty
        case .journal: return !journalBody.trimmingCharacters(in: .whitespaces).isEmpty || journalImage != nil || !title.trimmingCharacters(in: .whitespaces).isEmpty
        default:       return !title.trimmingCharacters(in: .whitespaces).isEmpty
        }
    }

    private var isEditing: Bool { editingItem != nil }

    @State private var showingDeleteConfirm = false

    var body: some View {
        Form {
            if type == .note {
                Section {
                    HStack(spacing: 10) {
                        Text(type.emoji).font(.title2)
                        TextField("Title (optional)", text: $title)
                    }
                    Toggle("Set time", isOn: $hasTime)
                    if hasTime {
                        DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
                    }
                }
                Section("Content") {
                    TextField("Write your note...", text: $noteContent, axis: .vertical)
                        .lineLimit(5...12)
                }

            } else if type == .journal {
                Section {
                    HStack(spacing: 10) {
                        Text(type.emoji).font(.title2)
                        TextField("Title (optional)", text: $title)
                    }
                    Toggle("Set time", isOn: $hasTime)
                    if hasTime {
                        DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
                    }
                }
                Section("Photo") {
                    PhotosPicker(selection: $selectedPhoto, matching: .images) {
                        if let image = journalImage {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(maxWidth: .infinity)
                                .frame(height: 200)
                                .clipped()
                                .cornerRadius(10)
                        } else {
                            HStack(spacing: 10) {
                                Image(systemName: "camera.fill")
                                Text("Add Photo")
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 80)
                            .foregroundStyle(theme.ink2)
                        }
                    }
                    .buttonStyle(.plain)
                }
                Section("Caption") {
                    TextField("Write about this moment…", text: $journalBody, axis: .vertical)
                        .lineLimit(5...15)
                }

            } else {
                Section {
                    HStack(spacing: 10) {
                        Text(type.emoji).font(.title2)
                        TextField(titlePlaceholder, text: $title)
                    }
                    Toggle("Set time", isOn: $hasTime)
                    if hasTime {
                        DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
                    }
                    if NotificationService.notifiableTypes.contains(type.rawValue) {
                        Toggle(isOn: $reminderEnabled) {
                            Label(
                                reminderEnabled ? "Reminder on" : "Reminder off",
                                systemImage: reminderEnabled ? "bell.fill" : "bell.slash"
                            )
                        }
                        .tint(theme.accent)
                    }
                }

                typeSpecificSection

                Section("Confirmation") {
                    TextField("Confirmation #", text: $confirmationNumber)
                        .autocorrectionDisabled()
                }

                Section("Notes") {
                    TextField("Additional notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }

            // Delete — only visible when editing an existing item
            if isEditing {
                Section {
                    Button(role: .destructive) {
                        showingDeleteConfirm = true
                    } label: {
                        HStack {
                            Spacer()
                            Label("Delete \(type.label)", systemImage: "trash")
                                .font(.system(size: 15, weight: .semibold))
                            Spacer()
                        }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(theme.bg)
        .navigationTitle(isEditing ? "Edit \(type.label)" : "Add \(type.label)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save", action: save)
                    .fontWeight(.semibold)
                    .disabled(!isValid)
            }
        }
        .onChange(of: selectedPhoto) {
            Task {
                if let data = try? await selectedPhoto?.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    await MainActor.run {
                        journalImageData = data
                        journalImage = image
                    }
                }
            }
        }
        .task {
            if let filename = existingPhotoFilename, journalImage == nil {
                journalImage = PhotoStore.load(filename)
            }
        }
        .sheet(item: $activeSearch) { target in
            PlaceSearchSheet(prompt: target.prompt) { result in
                applySearchResult(result, to: target)
                activeSearch = nil
            }
        }
        .confirmationDialog("Delete this \(type.label.lowercased())?",
                            isPresented: $showingDeleteConfirm,
                            titleVisibility: .visible) {
            Button("Delete \(type.label)", role: .destructive) { deleteItem() }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This cannot be undone.")
        }
    }

    // MARK: - Delete

    private func deleteItem() {
        guard let item = editingItem else { return }
        // Clean up any attached photo (journal/photo items)
        if let fn = item.details["photoFilename"] { PhotoStore.delete(fn) }
        modelContext.delete(item)
        onSave()
    }

    private func applySearchResult(_ result: PlaceResult, to target: SearchTarget) {
        switch target {
        case .placeAll:        title = result.name; placeAddress = result.address
        case .activityAll:     title = result.name; activityLocation = result.address
        case .restaurantAll:   title = result.name; restaurantAddress = result.address
        case .hotelAddress:    hotelAddress = result.address
        case .carPickup:       pickupLocation = result.address
        case .carDropoff:      dropoffLocation = result.address
        case .transportFrom:   fromLocation = result.address
        case .transportTo:     toLocation = result.address
        case .cruisePort:      port = result.address
        }
    }

    private var titlePlaceholder: String {
        switch type {
        case .flight:     return "Airline (e.g. United)"
        case .hotel:      return "Hotel name"
        case .car:        return "Rental company"
        case .restaurant: return "Restaurant name"
        case .activity:   return "Activity name"
        case .transport:  return "Description"
        case .cruise:     return "Cruise line"
        case .place:      return "Place name"
        case .note:       return ""
        case .journal:    return ""
        }
    }

    @ViewBuilder
    private var typeSpecificSection: some View {
        switch type {
        case .flight:
            Section("Flight Details") {
                TextField("Airline", text: $airline)
                TextField("Flight # (e.g. UA837)", text: $flightNumber).autocorrectionDisabled()
                HStack(spacing: 8) {
                    TextField("From", text: $origin).autocorrectionDisabled()
                    Image(systemName: "arrow.right").foregroundStyle(theme.ink3).font(.caption)
                    TextField("To", text: $flightDestination).autocorrectionDisabled()
                }
                TextField("Seat", text: $seat).autocorrectionDisabled()
                TextField("Terminal", text: $terminal).autocorrectionDisabled()
            }
        case .hotel:
            Section("Hotel Details") {
                searchRowButton(for: .hotelAddress)
                TextField("Address", text: $hotelAddress)
                DatePicker("Check-out", selection: $checkOut, in: day.date..., displayedComponents: .date)
            }
        case .car:
            Section("Car Rental Details") {
                TextField("Company (e.g. Hertz)", text: $carCompany)
                searchRowButton(for: .carPickup)
                TextField("Pickup location", text: $pickupLocation)
                searchRowButton(for: .carDropoff)
                TextField("Dropoff location", text: $dropoffLocation)
            }
        case .restaurant:
            Section("Reservation Details") {
                searchRowButton(for: .restaurantAll)
                TextField("Address", text: $restaurantAddress)
                TextField("Party size", text: $partySize).keyboardType(.numberPad)
            }
        case .activity:
            Section("Activity Details") {
                searchRowButton(for: .activityAll)
                TextField("Location / address", text: $activityLocation)
                TextField("Duration (e.g. 2 hours)", text: $duration)
            }
        case .transport:
            Section("Transport Details") {
                Picker("Type", selection: $transportType) {
                    ForEach(["Taxi", "Uber / Lyft", "Train", "Bus", "Shuttle", "Ferry", "Other"], id: \.self) { Text($0).tag($0) }
                }
                searchRowButton(for: .transportFrom)
                TextField("From", text: $fromLocation)
                searchRowButton(for: .transportTo)
                TextField("To", text: $toLocation)
            }
        case .cruise:
            Section("Cruise Details") {
                TextField("Cruise line", text: $cruiseLine)
                TextField("Ship name", text: $shipName)
                searchRowButton(for: .cruisePort)
                TextField("Port", text: $port)
                TextField("Cabin number", text: $cabin).autocorrectionDisabled()
            }
        case .place:
            Section("Location") {
                searchRowButton(for: .placeAll)
                TextField("Address", text: $placeAddress)
            }
        case .note, .journal:
            EmptyView()
        }
    }

    private func searchRowButton(for target: SearchTarget) -> some View {
        Button { activeSearch = target } label: {
            Label(target.prompt, systemImage: "map")
                .font(.subheadline)
                .foregroundStyle(theme.accent)
        }
    }

    private func save() {
        let itemTitle: String
        if type == .note {
            itemTitle = title.trimmingCharacters(in: .whitespaces).isEmpty ? "Note" : title.trimmingCharacters(in: .whitespaces)
        } else {
            itemTitle = title.trimmingCharacters(in: .whitespaces)
        }

        let item = editingItem ?? {
            let newItem = ItineraryItem(type: type, title: itemTitle, time: hasTime ? time : nil)
            newItem.day = day          // explicit back-relationship so Gallery grouping works
            day.items = (day.items ?? []) + [newItem]
            modelContext.insert(newItem)
            return newItem
        }()

        item.title = itemTitle
        item.time = hasTime ? time : nil
        item.confirmationNumber = confirmationNumber.isEmpty ? nil : confirmationNumber
        item.notes = notes.isEmpty ? nil : notes

        switch type {
        case .flight:
            item.details["airline"] = airline; item.details["flightNumber"] = flightNumber
            item.details["origin"] = origin; item.details["destination"] = flightDestination
            item.details["seat"] = seat; item.details["terminal"] = terminal
        case .hotel:
            item.details["address"] = hotelAddress
            item.details["checkOut"] = ISO8601DateFormatter().string(from: checkOut)
        case .car:
            item.details["company"] = carCompany
            item.details["pickupLocation"] = pickupLocation; item.details["dropoffLocation"] = dropoffLocation
        case .restaurant:
            item.details["address"] = restaurantAddress; item.details["partySize"] = partySize
        case .activity:
            item.details["location"] = activityLocation; item.details["duration"] = duration
        case .transport:
            item.details["transportType"] = transportType
            item.details["from"] = fromLocation; item.details["to"] = toLocation
        case .cruise:
            item.details["cruiseLine"] = cruiseLine; item.details["shipName"] = shipName
            item.details["port"] = port; item.details["cabin"] = cabin
        case .place:
            item.details["address"] = placeAddress
        case .note:
            item.details["content"] = noteContent
        case .journal:
            item.details["content"] = journalBody
            if selectedPhoto != nil {
                // User picked a new photo — use stored data to avoid async race condition
                let imageToSave = journalImageData.flatMap { UIImage(data: $0) } ?? journalImage
                if let image = imageToSave {
                    if let old = existingPhotoFilename { PhotoStore.delete(old) }
                    if let filename = PhotoStore.save(image) {
                        item.details["photoFilename"] = filename
                    }
                }
            } else if let existing = existingPhotoFilename {
                // Editing without replacing — preserve the existing photo reference
                item.details["photoFilename"] = existing
            }
        }

        // Apply reminder preference and reschedule
        if NotificationService.notifiableTypes.contains(item.typeRaw) {
            notifService.setMuted(item, muted: !reminderEnabled)
            if reminderEnabled {
                notifService.schedule(for: item)
            } else {
                notifService.cancel(for: item)
            }
        }

        onSave()
    }
}

// MARK: - Search target enum

enum SearchTarget: String, Identifiable {
    case placeAll, activityAll, restaurantAll
    case hotelAddress
    case carPickup, carDropoff
    case transportFrom, transportTo
    case cruisePort

    var id: String { rawValue }

    var prompt: String {
        switch self {
        case .placeAll:       return "Search place or address"
        case .activityAll:    return "Search activity or attraction"
        case .restaurantAll:  return "Search restaurant"
        case .hotelAddress:   return "Search hotel address"
        case .carPickup:      return "Search pickup location"
        case .carDropoff:     return "Search dropoff location"
        case .transportFrom:  return "Search departure location"
        case .transportTo:    return "Search arrival location"
        case .cruisePort:     return "Search port"
        }
    }
}
