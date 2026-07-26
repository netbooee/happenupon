import SwiftUI
import SwiftData

struct ParseEmailSheet: View {
    let trip: Trip
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @EnvironmentObject private var store: StoreService

    @State private var emailText = ""
    @State private var isParsing = false
    @State private var parsedBookings: [ParsedBooking]?
    @State private var errorMessage: String?

    // Single-booking review state
    @State private var reviewTitle = ""
    @State private var reviewConf = ""
    @State private var reviewNotes = ""
    @State private var reviewTime = Date()
    @State private var reviewHasTime = false
    @State private var selectedDayIndex = 0

    // Multi-booking review state (one day-index per booking)
    @State private var multiDayIndices: [Int] = []

    private var sortedDays: [TripDay] { trip.sortedDays }

    var body: some View {
        NavigationStack {
            if let bookings = parsedBookings {
                if bookings.count == 1 {
                    reviewView(booking: bookings[0])
                } else {
                    multiReviewView(bookings: bookings)
                }
            } else {
                pasteView
            }
        }
    }

    // MARK: - Paste view

    private var pasteView: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    Text("Paste a flight, hotel, car rental, restaurant, or activity confirmation below.")
                        .font(.subheadline)
                        .foregroundStyle(theme.ink2)
                }
                Section("Confirmation Email or Text") {
                    TextEditor(text: $emailText)
                        .frame(minHeight: 200)
                        .font(.caption)
                        .foregroundStyle(theme.ink)
                }
            }
            .scrollContentBackground(.hidden)
            .background(theme.bg)

            VStack(spacing: 12) {
                if let error = errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                Button {
                    Task { await runParse() }
                } label: {
                    if isParsing {
                        HStack { ProgressView().tint(.white).padding(.trailing, 4); Text("Parsing…") }
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("Parse & Fill")
                            .frame(maxWidth: .infinity)
                            .fontWeight(.semibold)
                    }
                }
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(
                    (emailText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isParsing)
                        ? theme.accent.opacity(0.4) : theme.accent,
                    in: Capsule()
                )
                .buttonStyle(.plain)
                .disabled(emailText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isParsing)
                .padding(.horizontal)
            }
            .padding(.vertical)
            .background(theme.bg)
        }
        .background(theme.bg)
        .navigationTitle("Add from Email")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
        }
    }

    // MARK: - Single booking review

    private func reviewView(booking: ParsedBooking) -> some View {
        Form {
            if booking.uncertain {
                Section {
                    Label("Some fields may need review — please check before saving.", systemImage: "exclamationmark.triangle")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }

            if dateOutsideTrip(booking.departureDate) {
                Section {
                    Label(
                        "The date \(booking.departureDate) is outside \(trip.name)'s dates. You may need to add this to a different trip.",
                        systemImage: "calendar.badge.exclamationmark"
                    )
                    .font(.caption)
                    .foregroundStyle(.red)
                }
            }

            Section("Detected: \(booking.type.emoji) \(booking.type.label)") {
                HStack {
                    Text(booking.type.emoji).font(.title2)
                    TextField("Title", text: $reviewTitle)
                }
                Toggle("Set time", isOn: $reviewHasTime)
                if reviewHasTime {
                    DatePicker("Time", selection: $reviewTime, displayedComponents: .hourAndMinute)
                }
            }

            if !booking.details.isEmpty {
                Section("Parsed Details") {
                    ForEach(detailRows(booking), id: \.0) { label, value in
                        if !value.isEmpty {
                            HStack {
                                Text(label).foregroundStyle(theme.ink2)
                                Spacer()
                                Text(value).multilineTextAlignment(.trailing)
                            }
                            .font(.subheadline)
                        }
                    }
                }
            }

            Section("Confirmation") {
                TextField("Confirmation #", text: $reviewConf).autocorrectionDisabled()
            }

            Section("Notes") {
                TextField("Notes", text: $reviewNotes, axis: .vertical).lineLimit(3...5)
            }

            if sortedDays.count > 1 {
                Section("Add to Day") {
                    Picker("Day", selection: $selectedDayIndex) {
                        ForEach(Array(sortedDays.enumerated()), id: \.offset) { i, day in
                            Text("Day \(i + 1) · \(day.date, format: .dateTime.month(.abbreviated).day())")
                                .tag(i)
                        }
                    }
                }
            }

            Section {
                Button("Try Again") {
                    parsedBookings = nil
                    errorMessage = nil
                }
                .foregroundStyle(theme.ink2)
            }
        }
        .scrollContentBackground(.hidden)
        .background(theme.bg)
        .navigationTitle("Review & Save")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save", action: saveSingleItem)
                    .fontWeight(.semibold)
                    .disabled(reviewTitle.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    // MARK: - Multi booking review

    private func multiReviewView(bookings: [ParsedBooking]) -> some View {
        Form {
            Section {
                Label("\(bookings.count) bookings found — assign each to a day, then save.", systemImage: "checkmark.circle")
                    .font(.subheadline)
                    .foregroundStyle(theme.ink2)
            }

            ForEach(Array(bookings.enumerated()), id: \.offset) { i, booking in
                Section {
                    HStack(spacing: 10) {
                        Text(booking.type.emoji).font(.title2)
                        VStack(alignment: .leading, spacing: 2) {
                            // For hotels show Check-in / Check-out label
                            let roleLabel: String = {
                                if booking.type == .hotel {
                                    return booking.details["eventRole"] == "checkout"
                                        ? "\(booking.title) — Check-out"
                                        : "\(booking.title) — Check-in"
                                }
                                return booking.title.isEmpty ? booking.type.label : booking.title
                            }()
                            Text(roleLabel)
                                .font(.subheadline.weight(.semibold))
                            HStack(spacing: 6) {
                                if !booking.departureDate.isEmpty {
                                    Text(booking.departureDate)
                                        .font(.caption).foregroundStyle(theme.ink2)
                                }
                                if !booking.departureTime.isEmpty {
                                    Text("· \(booking.departureTime)")
                                        .font(.caption).foregroundStyle(theme.ink2)
                                }
                            }
                            if !booking.notes.isEmpty {
                                Text(booking.notes)
                                    .font(.caption).foregroundStyle(theme.ink2)
                            }
                        }
                    }

                    ForEach(detailRows(booking), id: \.0) { label, value in
                        if !value.isEmpty {
                            HStack {
                                Text(label).foregroundStyle(theme.ink2).font(.caption)
                                Spacer()
                                Text(value).font(.caption).multilineTextAlignment(.trailing)
                            }
                        }
                    }

                    if dateOutsideTrip(booking.departureDate) {
                        Label(
                            "\(booking.departureDate) is outside this trip's dates — check you're in the right trip.",
                            systemImage: "calendar.badge.exclamationmark"
                        )
                        .font(.caption)
                        .foregroundStyle(.red)
                    }

                    if sortedDays.count > 1 && i < multiDayIndices.count {
                        Picker("Add to Day", selection: Binding(
                            get: { multiDayIndices[i] },
                            set: { multiDayIndices[i] = $0 }
                        )) {
                            ForEach(Array(sortedDays.enumerated()), id: \.offset) { d, day in
                                Text("Day \(d + 1) · \(day.date, format: .dateTime.month(.abbreviated).day())")
                                    .tag(d)
                            }
                        }
                        .font(.subheadline)
                    }
                } header: {
                    Text("Item \(i + 1) of \(bookings.count)")
                }
            }

            Section {
                Button("Try Again") {
                    parsedBookings = nil
                    errorMessage = nil
                }
                .foregroundStyle(theme.ink2)
            }
        }
        .scrollContentBackground(.hidden)
        .background(theme.bg)
        .navigationTitle("Review & Save All")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save All") { saveAllItems() }
                    .fontWeight(.semibold)
            }
        }
    }

    // MARK: - Date matching helpers

    /// True when the parsed date string falls entirely outside this trip's date range.
    /// Used to warn the user they may have opened the wrong trip.
    private func dateOutsideTrip(_ dateString: String) -> Bool {
        guard !dateString.isEmpty else { return false }
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        guard let date = fmt.date(from: dateString) else { return false }
        let cal  = Calendar.current
        let day  = cal.startOfDay(for: date)
        let start = cal.startOfDay(for: trip.startDate)
        let end   = cal.startOfDay(for: trip.endDate)
        return day < start || day > end
    }

    /// Finds the trip day index that matches a "YYYY-MM-DD" string, or returns 0.
    private func dayIndex(for dateString: String) -> Int {
        guard !dateString.isEmpty else { return 0 }
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        // No timezone override — parse in the device's local timezone so Jul 10 stays Jul 10
        guard let date = fmt.date(from: dateString) else { return 0 }
        let cal = Calendar.current
        let target = cal.startOfDay(for: date)
        return sortedDays.firstIndex(where: { cal.startOfDay(for: $0.date) == target }) ?? 0
    }

    // MARK: - Detail rows helper

    private func detailRows(_ booking: ParsedBooking) -> [(String, String)] {
        switch booking.type {
        case .flight:
            return [
                ("Airline",  booking.details["airline"] ?? ""),
                ("Flight",   booking.details["flightNumber"] ?? ""),
                ("Route",    [booking.details["origin"], booking.details["destination"]].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " → ")),
                ("Seat",     booking.details["seat"] ?? ""),
                ("Terminal", booking.details["terminal"] ?? "")
            ]
        case .hotel:
            let cinDate  = booking.details["checkInDate"]  ?? ""
            let cinTime  = booking.details["checkInTime"]  ?? ""
            let coutDate = booking.details["checkOutDate"] ?? ""
            let coutTime = booking.details["checkOutTime"] ?? ""
            return [
                ("Check-in",  [cinDate,  cinTime ].filter { !$0.isEmpty }.joined(separator: " ")),
                ("Check-out", [coutDate, coutTime].filter { !$0.isEmpty }.joined(separator: " ")),
                ("Nights",    booking.details["nights"]  ?? ""),
                ("Guests",    booking.details["guests"]  ?? ""),
                ("Address",   booking.details["address"] ?? "")
            ]
        case .car:
            return [
                ("Company",  booking.details["company"] ?? ""),
                ("Pickup",   booking.details["pickupLocation"] ?? ""),
                ("Dropoff",  booking.details["dropoffLocation"] ?? "")
            ]
        case .restaurant:
            return [
                ("Address",  booking.details["address"] ?? ""),
                ("Guests",   booking.details["partySize"] ?? "")
            ]
        case .activity:
            return [
                ("Location", booking.details["location"] ?? ""),
                ("Duration", booking.details["duration"] ?? "")
            ]
        default: return []
        }
    }

    // MARK: - Actions

    private func runParse() async {
        isParsing = true
        errorMessage = nil
        do {
            let results = try await ParseService.parse(text: emailText, isPro: store.isPro)
            parsedBookings = results

            if results.count == 1 {
                let result = results[0]
                reviewTitle = result.title
                reviewConf  = result.confirmationNumber
                reviewNotes = result.notes
                // Auto-match day from parsed date (works for hotels, flights, etc.)
                selectedDayIndex = dayIndex(for: result.departureDate)
                if !result.departureTime.isEmpty {
                    let parts = result.departureTime.split(separator: ":").compactMap { Int($0) }
                    if parts.count == 2 {
                        var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
                        comps.hour = parts[0]; comps.minute = parts[1]
                        reviewTime = Calendar.current.date(from: comps) ?? Date()
                        reviewHasTime = true
                    }
                }
            } else {
                multiDayIndices = results.map { dayIndex(for: $0.departureDate) }
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        isParsing = false
    }

    private func saveSingleItem() {
        guard selectedDayIndex < sortedDays.count, let booking = parsedBookings?.first else { return }
        let day = sortedDays[selectedDayIndex]
        let item = makeItem(from: booking, time: reviewHasTime ? reviewTime : nil)
        item.confirmationNumber = reviewConf.isEmpty ? nil : reviewConf
        item.notes = reviewNotes.isEmpty ? nil : reviewNotes
        item.title = reviewTitle.trimmingCharacters(in: .whitespaces)
        item.day = day
        day.items = (day.items ?? []) + [item]
        modelContext.insert(item)
        dismiss()
    }

    private func saveAllItems() {
        guard let bookings = parsedBookings else { return }
        for (i, booking) in bookings.enumerated() {
            let dayIndex = (i < multiDayIndices.count) ? multiDayIndices[i] : 0
            guard dayIndex < sortedDays.count else { continue }
            let day = sortedDays[dayIndex]

            var time: Date? = nil
            if !booking.departureTime.isEmpty {
                let parts = booking.departureTime.split(separator: ":").compactMap { Int($0) }
                if parts.count == 2 {
                    // Prefer the parsed departure date; fall back to the selected day's date
                    let baseDate: Date
                    if !booking.departureDate.isEmpty {
                        let fmt = DateFormatter()
                        fmt.dateFormat = "yyyy-MM-dd"
                        baseDate = fmt.date(from: booking.departureDate) ?? day.date
                    } else {
                        baseDate = day.date
                    }
                    var comps = Calendar.current.dateComponents([.year, .month, .day], from: baseDate)
                    comps.hour = parts[0]; comps.minute = parts[1]
                    time = Calendar.current.date(from: comps)
                }
            }

            let item = makeItem(from: booking, time: time)
            item.confirmationNumber = booking.confirmationNumber.isEmpty ? nil : booking.confirmationNumber
            item.notes = booking.notes.isEmpty ? nil : booking.notes
            item.day = day
            day.items = (day.items ?? []) + [item]
            modelContext.insert(item)
        }
        dismiss()
    }

    private func makeItem(from booking: ParsedBooking, time: Date?) -> ItineraryItem {
        var title = booking.title.trimmingCharacters(in: .whitespaces).isEmpty ? booking.type.label : booking.title
        if booking.type == .hotel {
            title += booking.details["eventRole"] == "checkout" ? " — Check-out" : " — Check-in"
        }
        let item = ItineraryItem(type: booking.type, title: title, time: time)
        item.details = booking.details
        return item
    }
}
