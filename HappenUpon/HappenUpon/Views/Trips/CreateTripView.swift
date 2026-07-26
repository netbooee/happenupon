import SwiftUI
import SwiftData
import PhotosUI

struct CreateTripView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme

    @State private var name        = ""
    @State private var destination = ""
    @State private var emoji       = "🌍"
    @State private var startDate   = Date()
    @State private var endDate     = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
    @State private var showingEmojiPicker = false
    @State private var photoItem: PhotosPickerItem?
    @State private var heroImage: UIImage?

    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        endDate >= startDate
    }

    private var nightCount: Int {
        Calendar.current.dateComponents([.day], from: startDate, to: endDate).day ?? 0
    }

    // Live gradient preview using destination (or name as fallback)
    private var gradientColors: [Color] {
        DestinationGradient.colors(for: destination.isEmpty ? name : destination)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                theme.bg.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 0) {

                        // ── Hero photo preview ─────────────────────────
                        heroSection
                            .padding(.horizontal, 16)
                            .padding(.top, 16)
                            .padding(.bottom, 8)

                        // ── Form fields ───────────────────────────────
                        VStack(spacing: 12) {
                            tripDetailsCard
                            datesCard
                            nightsRow
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 32)
                    }
                }
            }
            .navigationTitle("New Trip")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(theme.ink2)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button { saveTrip() } label: {
                        Text("Add")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(theme.accent.opacity(isValid ? 1 : 0.4), in: Capsule())
                    }
                    .disabled(!isValid)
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
        }
    }

    // MARK: - Hero Section

    private var heroSection: some View {
        ZStack(alignment: .bottomTrailing) {
            // Preview
            Group {
                if let heroImage {
                    Image(uiImage: heroImage)
                        .resizable()
                        .scaledToFill()
                } else {
                    // Live gradient from destination / name as it's typed
                    LinearGradient(
                        colors: gradientColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .overlay {
                        // Emoji preview centered on gradient
                        VStack(spacing: 6) {
                            Text(emoji)
                                .font(.system(size: 40))
                            if !name.isEmpty {
                                Text(name)
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.9))
                                    .lineLimit(1)
                            } else {
                                Text("Your trip")
                                    .font(.system(size: 17, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.5))
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 180)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 20))

            // Camera / change button (bottom-right)
            PhotosPicker(selection: $photoItem, matching: .images) {
                HStack(spacing: 5) {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 12, weight: .semibold))
                    Text(heroImage == nil ? "Add Photo" : "Change")
                        .font(.system(size: 12, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(.ultraThinMaterial, in: Capsule())
            }
            .padding(12)

            // Remove button (top-left, only when photo selected)
            if heroImage != nil {
                VStack {
                    HStack {
                        Button {
                            heroImage = nil
                            photoItem = nil
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 22))
                                .foregroundStyle(.white)
                                .shadow(radius: 2)
                        }
                        .padding(10)
                        Spacer()
                    }
                    Spacer()
                }
            }
        }
        .shadow(color: .black.opacity(0.08), radius: 16, x: 0, y: 6)
    }

    // MARK: - Trip Details Card

    private var tripDetailsCard: some View {
        VStack(spacing: 0) {
            // Eyebrow
            sectionHeader("TRIP DETAILS")

            VStack(spacing: 0) {
                // Emoji + Name row
                HStack(spacing: 12) {
                    Button { showingEmojiPicker = true } label: {
                        Text(emoji)
                            .font(.title2)
                            .frame(width: 44, height: 44)
                            .background(theme.surfaceAlt, in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)

                    TextField("Trip name", text: $name)
                        .font(.system(size: 16))
                        .foregroundStyle(theme.ink)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)

                Divider().padding(.leading, 14)

                // Destination row
                HStack(spacing: 10) {
                    Image(systemName: "mappin")
                        .font(.system(size: 14))
                        .foregroundStyle(theme.ink3)
                        .frame(width: 16)
                    TextField("Destination", text: $destination)
                        .font(.system(size: 16))
                        .foregroundStyle(theme.ink)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
            }
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(theme.divider, lineWidth: 0.5))
        }
    }

    // MARK: - Dates Card

    private var datesCard: some View {
        VStack(spacing: 0) {
            sectionHeader("DATES")

            VStack(spacing: 0) {
                DatePicker("Departs", selection: $startDate, displayedComponents: .date)
                    .font(.system(size: 16))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 4)
                    .onChange(of: startDate) { _, newStart in
                        if endDate < newStart { endDate = newStart }
                    }

                Divider().padding(.leading, 14)

                DatePicker("Returns", selection: $endDate,
                           in: startDate...,
                           displayedComponents: .date)
                    .font(.system(size: 16))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 4)
            }
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(theme.divider, lineWidth: 0.5))
        }
    }

    // MARK: - Nights summary

    private var nightsRow: some View {
        HStack {
            Image(systemName: "moon.stars")
                .font(.system(size: 13))
                .foregroundStyle(theme.ink3)
            Text("\(nightCount) night\(nightCount == 1 ? "" : "s")")
                .font(.system(size: 14))
                .foregroundStyle(theme.ink3)
            Spacer()
        }
        .padding(.horizontal, 6)
        .padding(.top, 2)
    }

    // MARK: - Section header

    private func sectionHeader(_ text: String) -> some View {
        HStack {
            Text(text)
                .font(.caption.bold())
                .tracking(0.12 * 11)
                .foregroundStyle(theme.ink3)
            Spacer()
        }
        .padding(.bottom, 6)
        .padding(.horizontal, 2)
    }

    // MARK: - Save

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

        // Save hero photo if picked
        if let heroImage,
           let urlString = HeroPhotoService.save(heroImage, for: trip.id) {
            trip.heroPhotoURL = urlString
            trip.heroImageData = HeroPhotoService.loadData(urlString)
        }

        dismiss()
    }

    private func generateDays(for trip: Trip) {
        let calendar = Calendar.current
        var date = calendar.startOfDay(for: startDate)
        let end  = calendar.startOfDay(for: endDate)
        while date <= end {
            let day = TripDay(date: date)
            trip.days = (trip.days ?? []) + [day]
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
    @Environment(\.theme) private var theme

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
            ZStack {
                theme.bg.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        emojiSection(title: "Travel & Places", emojis: travelEmojis)
                        emojiSection(title: "Country Flags", emojis: flagEmojis)
                    }
                    .padding()
                }
            }
            .navigationTitle("Choose Emoji")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(theme.ink2)
                }
            }
        }
    }

    private func emojiSection(title: String, emojis: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(.caption.bold())
                .tracking(0.12 * 11)
                .foregroundStyle(theme.ink3)
                .padding(.horizontal, 2)
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(emojis, id: \.self) { e in
                    Button {
                        selected = e
                        dismiss()
                    } label: {
                        Text(e)
                            .font(.system(size: 32))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                selected == e ? theme.accentSoft : Color.clear,
                                in: RoundedRectangle(cornerRadius: 10)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
