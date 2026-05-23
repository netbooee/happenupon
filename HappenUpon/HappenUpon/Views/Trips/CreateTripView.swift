import SwiftUI
import SwiftData

struct CreateTripView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var destination = ""
    @State private var emoji = "🌍"
    @State private var startDate = Date()
    @State private var endDate = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
    @State private var showingEmojiPicker = false

    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        endDate >= startDate
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Trip Details") {
                    HStack(spacing: 12) {
                        Button {
                            showingEmojiPicker = true
                        } label: {
                            Text(emoji)
                                .font(.title)
                                .frame(width: 44, height: 44)
                                .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)

                        TextField("Trip name (e.g. Tokyo Adventure)", text: $name)
                    }
                    TextField("Destination (optional)", text: $destination)
                }

                Section("Dates") {
                    DatePicker("Departs", selection: $startDate, displayedComponents: .date)
                        .onChange(of: startDate) { _, newStart in
                            if endDate < newStart {
                                endDate = newStart
                            }
                        }
                    DatePicker("Returns", selection: $endDate,
                               in: startDate...,
                               displayedComponents: .date)
                }

                Section {
                    let nights = Calendar.current.dateComponents([.day], from: startDate, to: endDate).day ?? 0
                    Text("\(nights) night\(nights == 1 ? "" : "s")")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("New Trip")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { saveTrip() }
                        .disabled(!isValid)
                        .fontWeight(.semibold)
                }
            }
            .sheet(isPresented: $showingEmojiPicker) {
                TripEmojiPicker(selected: $emoji)
            }
        }
    }

    private func saveTrip() {
        let trip = Trip(
            name: name.trimmingCharacters(in: .whitespaces),
            destination: destination.trimmingCharacters(in: .whitespaces),
            emoji: emoji,
            startDate: startDate,
            endDate: endDate
        )
        modelContext.insert(trip)
        generateDays(for: trip)
        dismiss()
    }

    private func generateDays(for trip: Trip) {
        let calendar = Calendar.current
        var date = calendar.startOfDay(for: startDate)
        let end = calendar.startOfDay(for: endDate)
        while date <= end {
            let day = TripDay(date: date)
            trip.days.append(day)
            modelContext.insert(day)
            guard let next = calendar.date(byAdding: .day, value: 1, to: date) else { break }
            date = next
        }
    }
}

// MARK: - Emoji Picker

struct TripEmojiPicker: View {
    @Binding var selected: String
    @Environment(\.dismiss) private var dismiss

    private let travelEmojis: [String] = [
        "🌍","🌎","🌏","🗺️","🧭","✈️","🛫","🛬","🚀","🚁",
        "🏖️","🏔️","🏙️","🏕️","🌴","🗽","🗼","🏰","🏯","⛩️",
        "🌊","🏝️","🌋","🏜️","🌅","🚢","🛳️","🚂","🚗","🛺",
        "🎿","🤿","🎭","🎨","🎪","🍜","🍕","🍣","🥘","🍷"
    ]

    private let flagEmojis: [String] = [
        "🇺🇸","🇬🇧","🇫🇷","🇩🇪","🇮🇹","🇪🇸","🇯🇵","🇨🇳","🇰🇷","🇦🇺",
        "🇨🇦","🇧🇷","🇲🇽","🇦🇷","🇮🇳","🇹🇭","🇻🇳","🇮🇩","🇸🇬","🇳🇿",
        "🇿🇦","🇪🇬","🇲🇦","🇦🇪","🇸🇦","🇮🇱","🇹🇷","🇬🇷","🇵🇹","🇳🇱",
        "🇧🇪","🇨🇭","🇦🇹","🇸🇪","🇳🇴","🇩🇰","🇫🇮","🇵🇱","🇨🇿","🇭🇺",
        "🇵🇪","🇨🇱","🇨🇴","🇨🇷","🇵🇭","🇲🇾","🇵🇾","🇺🇾","🇮🇸","🇵🇹"
    ]

    private let columns = Array(repeating: GridItem(.flexible()), count: 6)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    emojiSection(title: "Travel & Places", emojis: travelEmojis)
                    emojiSection(title: "Country Flags", emojis: flagEmojis)
                }
                .padding()
            }
            .navigationTitle("Choose an Emoji")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func emojiSection(title: String, emojis: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(emojis, id: \.self) { emoji in
                    Button {
                        selected = emoji
                        dismiss()
                    } label: {
                        Text(emoji)
                            .font(.system(size: 32))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(selected == emoji ? Color.accentColor.opacity(0.15) : .clear)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
