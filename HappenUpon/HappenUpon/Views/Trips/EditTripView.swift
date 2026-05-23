import SwiftUI
import SwiftData

struct EditTripView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let trip: Trip

    @State private var name: String
    @State private var destination: String
    @State private var emoji: String
    @State private var startDate: Date
    @State private var endDate: Date
    @State private var showingEmojiPicker = false

    init(trip: Trip) {
        self.trip = trip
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
                        .foregroundStyle(.secondary)
                }
            }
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
        }
    }

    private func save() {
        trip.name        = name.trimmingCharacters(in: .whitespaces)
        trip.destination = destination.trimmingCharacters(in: .whitespaces)
        trip.emoji       = emoji
        trip.startDate   = startDate
        trip.endDate     = endDate
        dismiss()
    }
}
