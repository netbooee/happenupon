import SwiftUI
import SwiftData

// MARK: - Flight Form (Add / Edit)

struct FlightFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss

    let day: TripDay
    let onSave: () -> Void
    let editingItem: ItineraryItem?

    // Fields
    @State private var airline           = ""
    @State private var flightNumber      = ""
    @State private var origin            = ""   // airport code e.g. LAX
    @State private var destination       = ""   // airport code e.g. NRT
    @State private var seat              = ""
    @State private var cabin             = ""
    @State private var duration          = ""
    @State private var terminal          = ""
    @State private var hasTime           = true
    @State private var departureTime: Date
    @State private var confirmationNumber = ""
    @State private var notes             = ""

    var isEditing: Bool { editingItem != nil }

    @State private var showingDeleteConfirm = false

    private var isValid: Bool {
        !origin.trimmingCharacters(in: .whitespaces).isEmpty ||
        !destination.trimmingCharacters(in: .whitespaces).isEmpty ||
        !airline.trimmingCharacters(in: .whitespaces).isEmpty
    }

    init(day: TripDay, onSave: @escaping () -> Void, editingItem: ItineraryItem? = nil) {
        self.day         = day
        self.onSave      = onSave
        self.editingItem = editingItem

        let noon = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: day.date) ?? day.date

        if let item = editingItem {
            _airline            = State(initialValue: item.details["airline"] ?? "")
            _flightNumber       = State(initialValue: item.details["flightNumber"] ?? "")
            _origin             = State(initialValue: item.details["origin"] ?? "")
            _destination        = State(initialValue: item.details["destination"] ?? "")
            _seat               = State(initialValue: item.details["seat"] ?? "")
            _cabin              = State(initialValue: item.details["cabin"] ?? "")
            _duration           = State(initialValue: item.details["duration"] ?? "")
            _terminal           = State(initialValue: item.details["terminal"] ?? "")
            _confirmationNumber = State(initialValue: item.confirmationNumber ?? "")
            _notes              = State(initialValue: item.notes ?? "")
            _hasTime            = State(initialValue: item.time != nil)
            _departureTime      = State(initialValue: item.time ?? noon)
        } else {
            _departureTime = State(initialValue: noon)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            headerBar

            ScrollView {
                VStack(spacing: 0) {
                    flightHeroCard
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .padding(.bottom, 10)

                    shareButtonRow
                        .padding(.horizontal, 16)
                        .padding(.bottom, 16)

                    scheduleSection
                    flightDetailsSection
                    confirmationSection
                    notesSection
                    deleteSection

                    Spacer().frame(height: 40)
                }
            }
            .scrollContentBackground(.hidden)
            .background(theme.bg)
        }
        .background(theme.bg)
        .presentationDragIndicator(.visible)
        .confirmationDialog("Delete this flight?", isPresented: $showingDeleteConfirm,
                            titleVisibility: .visible) {
            Button("Delete Flight", role: .destructive) { deleteItem() }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This cannot be undone.")
        }
    }

    // MARK: - Header Bar

    private var headerBar: some View {
        HStack {
            Button("Cancel") { dismiss() }
                .foregroundStyle(theme.accent)
                .font(.system(size: 17))

            Spacer()

            Text(isEditing ? "Edit Flight" : "Add Flight")
                .font(.system(size: 16, weight: .semibold))
                .tracking(-0.2)
                .foregroundStyle(theme.ink)

            Spacer()

            Button { save() } label: {
                Text("Save")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(
                        theme.accent.opacity(isValid ? 1 : 0.4),
                        in: Capsule()
                    )
            }
            .disabled(!isValid)
        }
        .padding(.horizontal, 18)
        .padding(.top, 14)
        .padding(.bottom, 10)
        .background(theme.bg)
        .overlay(alignment: .bottom) {
            Rectangle().fill(theme.divider).frame(height: 0.5)
        }
    }

    // MARK: - Hero Route Card

    private var flightHeroCard: some View {
        ZStack {
            // Navy gradient background
            LinearGradient(
                colors: [Color(hex: "#1a2a44"), Color(hex: "#2e5b9b")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(spacing: 0) {
                airlineRow
                    .padding(.horizontal, 18)
                    .padding(.top, 18)
                    .padding(.bottom, 12)

                // Decorative dashed arc
                FlightArcShape()
                    .stroke(
                        style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [3, 4])
                    )
                    .foregroundStyle(.white.opacity(0.30))
                    .frame(height: 44)
                    .padding(.horizontal, 18)
                    .overlay {
                        // Endpoint dots
                        HStack {
                            Circle().fill(.white.opacity(0.35)).frame(width: 7, height: 7)
                            Spacer()
                            Circle().fill(.white.opacity(0.35)).frame(width: 7, height: 7)
                        }
                        .padding(.horizontal, 18)
                        .offset(y: 16)
                    }

                routeRow
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 18)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .shadow(color: Color(hex: "#1a2a44").opacity(0.35), radius: 20, x: 0, y: 10)
    }

    private var airlineRow: some View {
        HStack(spacing: 10) {
            // Airline code badge
            Text(airlineCode)
                .font(.system(size: 13, weight: .bold))
                .tracking(-0.3)
                .foregroundStyle(Color(hex: "#1a2a44"))
                .minimumScaleFactor(0.7)
                .frame(width: 32, height: 32)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 8))

            // Airline name + flight details
            VStack(alignment: .leading, spacing: 2) {
                Text(airline.isEmpty ? "Airline" : airline)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(airline.isEmpty ? .white.opacity(0.4) : .white)
                    .lineLimit(1)

                let subtitle = subtitleMeta
                Text(subtitle.isEmpty ? "Flight · Class" : subtitle)
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(subtitle.isEmpty ? .white.opacity(0.3) : .white.opacity(0.7))
            }

            Spacer()

            // Duration pill
            if !duration.isEmpty {
                Text(duration)
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(0.3)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(.white.opacity(0.18), in: Capsule())
            }
        }
    }

    private var routeRow: some View {
        HStack(alignment: .top) {
            // Origin
            VStack(alignment: .leading, spacing: 3) {
                Text(origin.isEmpty ? "---" : String(origin.prefix(5)).uppercased())
                    .font(.system(size: 38, weight: .bold))
                    .tracking(-1)
                    .foregroundStyle(origin.isEmpty ? .white.opacity(0.35) : .white)
                    .monospacedDigit()
                    .lineLimit(1)

                if hasTime {
                    Text(departureTime, format: .dateTime.hour().minute())
                        .font(.system(size: 12).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.75))
                }
            }

            Spacer()

            Image(systemName: "airplane")
                .font(.system(size: 20))
                .foregroundStyle(.white.opacity(0.85))
                .padding(.top, 10)

            Spacer()

            // Destination
            VStack(alignment: .trailing, spacing: 3) {
                Text(destination.isEmpty ? "---" : String(destination.prefix(5)).uppercased())
                    .font(.system(size: 38, weight: .bold))
                    .tracking(-1)
                    .foregroundStyle(destination.isEmpty ? .white.opacity(0.35) : .white)
                    .monospacedDigit()
                    .lineLimit(1)

                Text(destination.isEmpty ? "Arrival" : "Arrival")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
    }

    // MARK: - Share Buttons

    private var shareButtonRow: some View {
        HStack(spacing: 10) {
            ShareLink(item: shareMessage) {
                shareButtonLabel(icon: "paperplane.fill", title: "Share\nFlight")
            }
            ShareLink(item: takingOffMessage) {
                shareButtonLabel(icon: "airplane.departure", title: "Taking\nOff")
            }
            ShareLink(item: landedMessage) {
                shareButtonLabel(icon: "airplane.arrival", title: "Landed")
            }
        }
    }

    private func shareButtonLabel(icon: String, title: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .multilineTextAlignment(.center)
                .lineSpacing(1)
        }
        .foregroundStyle(theme.accent)
        .frame(maxWidth: .infinity)
        .frame(height: 62)
        .background(theme.accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(theme.accent.opacity(0.20), lineWidth: 1)
        )
    }

    // "Share My Flight" — full itinerary details for the recipient
    private var shareMessage: String {
        let tripName = day.trip.map { "\($0.emoji) \($0.name)" } ?? "my trip"
        var lines: [String] = []
        lines.append("I'm heading out on my \(tripName) trip! 🌍")
        if !flightNumber.isEmpty || !airline.isEmpty {
            let spaced = flightNumber.isEmpty ? "" : spacedFlightNumber(flightNumber)
            let flightLine = [airline, spaced].filter { !$0.isEmpty }.joined(separator: " · ")
            lines.append("Flight: \(flightLine)")
        }
        if !origin.isEmpty || !destination.isEmpty {
            let route = [origin.uppercased(), destination.uppercased()]
                .filter { !$0.isEmpty }.joined(separator: " → ")
            if !route.isEmpty { lines.append(route) }
        }
        if hasTime {
            let fmt = DateFormatter()
            fmt.timeStyle = .short; fmt.dateStyle = .medium
            lines.append("Departing: \(fmt.string(from: departureTime))")
        }
        if !seat.isEmpty { lines.append("Seat: \(seat)") }
        return lines.joined(separator: "\n")
    }

    // "Taking Off" — breezy, in-the-moment departure note
    private var takingOffMessage: String {
        var lines: [String] = ["Taking Off! 🛫"]
        var flightLine = ""
        if !origin.isEmpty || !destination.isEmpty {
            let route = [origin.uppercased(), destination.uppercased()]
                .filter { !$0.isEmpty }.joined(separator: " to ")
            flightLine = "Flying from \(route)"
        }
        if !flightNumber.isEmpty {
            let spaced = spacedFlightNumber(flightNumber)
            flightLine += flightLine.isEmpty ? "Flight \(spaced)" : " on \(spaced)"
        }
        if hasTime {
            let fmt = DateFormatter(); fmt.timeStyle = .short
            flightLine += " — takes off at \(fmt.string(from: departureTime))"
        }
        if !flightLine.isEmpty { lines.append(flightLine + ".") }
        lines.append("I'll be up in the air for a bit. Talk soon! ✈️")
        return lines.joined(separator: "\n")
    }

    // "Landed" — warm, relieved arrival message
    private var landedMessage: String {
        var lines: [String] = []
        let dest = destination.uppercased()
        if !dest.isEmpty {
            lines.append("The plane has landed! 🛬 Just touched down in \(dest) safe and sound.")
        } else {
            lines.append("The plane has landed! 🛬 Touched down safe and sound.")
        }
        if let trip = day.trip, !trip.name.isEmpty {
            lines.append("The \(trip.name) adventure officially begins! 🎉")
        } else {
            lines.append("The adventure officially begins! 🎉")
        }
        return lines.joined(separator: "\n")
    }

    /// Inserts a space between the letter prefix and digit suffix of a flight number
    /// (e.g. "JL062" → "JL 062", "AA100" → "AA 100") so iOS Messages data detection
    /// reliably recognises it as a tappable flight link. Already-spaced values pass through.
    private func spacedFlightNumber(_ raw: String) -> String {
        let letters = raw.prefix(while: { $0.isLetter })
        let digits  = raw.dropFirst(letters.count)
        guard !letters.isEmpty, !digits.isEmpty else { return raw }
        return "\(letters) \(digits)"
    }

    // MARK: - Schedule Section

    private var scheduleSection: some View {
        VStack(spacing: 0) {
            sectionEyebrow("SCHEDULE")

            VStack(spacing: 0) {
                HStack {
                    Text("Set departure time")
                        .font(.system(size: 16))
                        .foregroundStyle(theme.ink)
                    Spacer()
                    Toggle("", isOn: $hasTime)
                        .labelsHidden()
                        .tint(Color(hex: "#34c759"))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 13)

                if hasTime {
                    Divider().padding(.leading, 14)
                    HStack {
                        Text("Departure")
                            .font(.system(size: 16))
                            .foregroundStyle(theme.ink)
                        Spacer()
                        DatePicker("", selection: $departureTime, displayedComponents: .hourAndMinute)
                            .labelsHidden()
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 4)
                }
            }
            .formCard()
        }
    }

    // MARK: - Flight Details Section

    private var flightDetailsSection: some View {
        VStack(spacing: 0) {
            sectionEyebrow("FLIGHT DETAILS")

            VStack(spacing: 0) {
                labeledField("AIRLINE", placeholder: "e.g. Japan Airlines", text: $airline)
                hairline()

                labeledField("FLIGHT #", placeholder: "e.g. JL062", text: $flightNumber,
                             autocapitalization: .characters, disableAutocorrect: true)
                hairline()

                // From → To row
                HStack(alignment: .top, spacing: 0) {
                    VStack(alignment: .leading, spacing: 3) {
                        fieldLabel("FROM")
                        TextField("LAX", text: $origin)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(theme.ink)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.characters)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Image(systemName: "arrow.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(theme.ink3)
                        .padding(.horizontal, 10)
                        .padding(.top, 20)

                    VStack(alignment: .leading, spacing: 3) {
                        fieldLabel("TO")
                        TextField("NRT", text: $destination)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(theme.ink)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.characters)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                hairline()

                // Seat + Cabin row
                HStack(alignment: .top, spacing: 0) {
                    VStack(alignment: .leading, spacing: 3) {
                        fieldLabel("SEAT")
                        TextField("e.g. 12A", text: $seat)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(theme.ink)
                            .autocorrectionDisabled()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Rectangle()
                        .fill(theme.divider)
                        .frame(width: 0.5)
                        .frame(height: 44)
                        .padding(.top, 8)
                        .padding(.horizontal, 14)

                    VStack(alignment: .leading, spacing: 3) {
                        fieldLabel("CABIN")
                        TextField("Economy", text: $cabin)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(theme.ink)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                hairline()

                labeledField("DURATION", placeholder: "e.g. 11h 25m", text: $duration, isLast: true)
            }
            .formCard()
        }
    }

    // MARK: - Confirmation Section

    private var confirmationSection: some View {
        VStack(spacing: 0) {
            sectionEyebrow("CONFIRMATION")
            VStack(spacing: 0) {
                labeledField("CONFIRMATION #", placeholder: "e.g. XK72JL",
                             text: $confirmationNumber,
                             autocapitalization: .characters,
                             disableAutocorrect: true, isLast: true)
            }
            .formCard()
        }
    }

    // MARK: - Notes Section

    private var notesSection: some View {
        VStack(spacing: 0) {
            sectionEyebrow("NOTES")
            TextField("Additional notes…", text: $notes, axis: .vertical)
                .lineLimit(4...10)
                .font(.system(size: 15))
                .foregroundStyle(theme.ink)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .formCard()
        }
    }

    // MARK: - Shared UI helpers

    private func sectionEyebrow(_ text: String) -> some View {
        HStack {
            Text(text)
                .font(.caption.bold())
                .tracking(0.12 * 11)
                .foregroundStyle(theme.ink3)
            Spacer()
        }
        .padding(.horizontal, 18)
        .padding(.top, 20)
        .padding(.bottom, 6)
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .tracking(0.8)
            .foregroundStyle(theme.ink3)
    }

    private func hairline() -> some View {
        Rectangle()
            .fill(theme.divider)
            .frame(height: 0.5)
            .padding(.leading, 14)
    }

    private func labeledField(
        _ label: String,
        placeholder: String,
        text: Binding<String>,
        autocapitalization: TextInputAutocapitalization = .sentences,
        disableAutocorrect: Bool = false,
        isLast: Bool = false
    ) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            fieldLabel(label)
            TextField(placeholder, text: text)
                .font(.system(size: 16))
                .foregroundStyle(theme.ink)
                .autocorrectionDisabled(disableAutocorrect)
                .textInputAutocapitalization(autocapitalization)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    // MARK: - Computed helpers

    private var airlineCode: String {
        // Prefer 2-letter IATA prefix from flight number (e.g. "JL" from "JL062")
        let letters = flightNumber.prefix(while: { $0.isLetter })
        if letters.count >= 2 { return String(letters.prefix(2)).uppercased() }
        if letters.count == 1 { return String(letters).uppercased() }
        // Fall back to first 2 letters of airline name
        if airline.count >= 2 { return String(airline.prefix(2)).uppercased() }
        if !airline.isEmpty   { return String(airline.prefix(1)).uppercased() }
        return "✈"
    }

    private var subtitleMeta: String {
        [flightNumber.isEmpty ? nil : flightNumber, cabin.isEmpty ? nil : cabin]
            .compactMap { $0 }
            .joined(separator: " · ")
    }

    // MARK: - Delete

    @ViewBuilder
    private var deleteSection: some View {
        if isEditing {
            Button { showingDeleteConfirm = true } label: {
                HStack(spacing: 8) {
                    Image(systemName: "trash")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Delete Flight")
                        .font(.system(size: 15, weight: .semibold))
                }
                .foregroundStyle(.red)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(Color.red.opacity(0.15), lineWidth: 1))
            }
            .padding(.horizontal, 16)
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
        // Auto-generate title from route or airline
        let autoTitle: String
        if !origin.isEmpty || !destination.isEmpty {
            let o = origin.uppercased().isEmpty ? "???" : origin.uppercased()
            let d = destination.uppercased().isEmpty ? "???" : destination.uppercased()
            autoTitle = "\(o) → \(d)"
        } else if !airline.isEmpty {
            autoTitle = airline
        } else {
            autoTitle = "Flight"
        }

        let item: ItineraryItem
        if let existing = editingItem {
            item = existing
        } else {
            let newItem = ItineraryItem(type: .flight, title: autoTitle,
                                       time: hasTime ? departureTime : nil)
            newItem.day = day
            day.items = (day.items ?? []) + [newItem]
            modelContext.insert(newItem)
            item = newItem
        }

        item.title = autoTitle
        item.time  = hasTime ? departureTime : nil
        item.confirmationNumber = confirmationNumber.isEmpty ? nil : confirmationNumber
        item.notes = notes.isEmpty ? nil : notes

        item.details["airline"]      = airline
        item.details["flightNumber"] = flightNumber
        item.details["origin"]       = origin.uppercased()
        item.details["destination"]  = destination.uppercased()
        item.details["seat"]         = seat
        item.details["terminal"]     = terminal
        item.details["cabin"]        = cabin
        item.details["duration"]     = duration

        onSave()
    }
}

// MARK: - Dashed arc shape

private struct FlightArcShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let bottom = rect.maxY
        p.move(to: CGPoint(x: 0, y: bottom))
        p.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: bottom),
            control: CGPoint(x: rect.midX, y: rect.minY)
        )
        return p
    }
}

// formCard() is defined in Views/Shared/FormCardModifier.swift
