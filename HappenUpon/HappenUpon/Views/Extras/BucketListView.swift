import SwiftUI

// MARK: - Data model

struct BucketDestination: Codable, Identifiable {
    var id:        String = UUID().uuidString
    var country:   String
    var city:      String
    var notes:     String
    var createdAt: Date   = Date()
}

// MARK: - Country list (from system locale)

private let allCountries: [String] = {
    Locale.Region.isoRegions
        .compactMap { Locale.current.localizedString(forRegionCode: $0.identifier) }
        .sorted()
}()

// MARK: - Type-ahead country picker

private struct CountryPickerField: View {
    @Environment(\.theme) private var theme
    @Binding var selection: String

    @State private var query:    String = ""
    @State private var expanded: Bool   = false
    @FocusState private var focused: Bool

    private var matches: [String] {
        guard !query.isEmpty else {
            return Array(allCountries.prefix(8))
        }
        return allCountries
            .filter { $0.localizedCaseInsensitiveContains(query) }
            .prefix(8)
            .map { $0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Input row
            HStack(spacing: 10) {
                Image(systemName: "globe")
                    .font(.system(size: 14))
                    .foregroundStyle(theme.ink3)

                TextField("Search country…", text: $query)
                    .font(.system(size: 15))
                    .foregroundStyle(theme.ink)
                    .autocorrectionDisabled()
                    .focused($focused)
                    .onChange(of: query) { _, _ in expanded = true }
                    .onChange(of: focused) { _, val in
                        if val { expanded = true }
                    }
                    .onAppear {
                        // Pre-fill query with existing selection
                        if !selection.isEmpty { query = selection }
                    }

                if !query.isEmpty {
                    Button {
                        query = ""; selection = ""; expanded = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(theme.ink3)
                            .font(.system(size: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)

            // Dropdown
            if expanded && focused {
                Divider().padding(.leading, 14)

                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(matches, id: \.self) { country in
                            Button {
                                selection = country
                                query     = country
                                expanded  = false
                                focused   = false
                            } label: {
                                HStack {
                                    Text(country)
                                        .font(.system(size: 15))
                                        .foregroundStyle(theme.ink)
                                    Spacer()
                                    if selection == country {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(theme.accent)
                                    }
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 11)
                                .background(
                                    selection == country ? theme.accentSoft : Color.clear
                                )
                            }
                            .buttonStyle(.plain)

                            if country != matches.last {
                                Divider().padding(.leading, 14)
                            }
                        }

                        if matches.isEmpty {
                            Text("No countries match \"\(query)\"")
                                .font(.system(size: 13))
                                .foregroundStyle(theme.ink3)
                                .padding(14)
                        }
                    }
                }
                .frame(maxHeight: 260)
            }
        }
        .background(theme.surface, in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(focused ? theme.accent.opacity(0.5) : Color.black.opacity(0.06),
                        lineWidth: focused ? 1.5 : 0.5)
        )
        .animation(.easeInOut(duration: 0.15), value: expanded && focused)
    }
}

// MARK: - Add / edit sheet

private struct BucketEditSheet: View {
    @Environment(\.theme)   private var theme
    @Environment(\.dismiss) private var dismiss

    let editing: BucketDestination?
    let onSave:   (BucketDestination) -> Void
    let onDelete: (() -> Void)?

    @State private var country: String
    @State private var city:    String
    @State private var notes:   String
    @State private var showDeleteConfirm = false

    init(
        editing: BucketDestination? = nil,
        onSave: @escaping (BucketDestination) -> Void,
        onDelete: (() -> Void)? = nil
    ) {
        self.editing  = editing
        self.onSave   = onSave
        self.onDelete = onDelete
        _country = State(initialValue: editing?.country ?? "")
        _city    = State(initialValue: editing?.city    ?? "")
        _notes   = State(initialValue: editing?.notes   ?? "")
    }

    private var canSave: Bool {
        !country.trimmingCharacters(in: .whitespaces).isEmpty &&
        !city.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            ZStack {
                theme.bg.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {

                        // Country
                        eyebrow("Country")
                        CountryPickerField(selection: $country)
                            .padding(.horizontal, 16)

                        // City
                        eyebrow("City")
                        HStack(spacing: 10) {
                            Image(systemName: "building.2")
                                .font(.system(size: 14))
                                .foregroundStyle(theme.ink3)
                            TextField("e.g. Porto", text: $city)
                                .font(.system(size: 15))
                                .foregroundStyle(theme.ink)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(theme.surface, in: RoundedRectangle(cornerRadius: 14))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(Color.black.opacity(0.06), lineWidth: 0.5)
                        )
                        .padding(.horizontal, 16)

                        // Notes
                        eyebrow("Notes")
                        TextEditor(text: $notes)
                            .font(.system(size: 15))
                            .foregroundStyle(theme.ink)
                            .scrollContentBackground(.hidden)
                            .frame(minHeight: 100, maxHeight: 160)
                            .padding(12)
                            .background(theme.surface, in: RoundedRectangle(cornerRadius: 14))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(Color.black.opacity(0.06), lineWidth: 0.5)
                            )
                            .padding(.horizontal, 16)
                            .overlay(alignment: .topLeading) {
                                if notes.isEmpty {
                                    Text("Why this place? Best season, things to do…")
                                        .font(.system(size: 15))
                                        .foregroundStyle(theme.ink3)
                                        .padding(.leading, 28)
                                        .padding(.top, 20)
                                        .allowsHitTesting(false)
                                }
                            }

                        // Delete (edit mode only)
                        if editing != nil {
                            Button {
                                showDeleteConfirm = true
                            } label: {
                                Text("Remove from bucket list")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(.red)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(theme.surface, in: RoundedRectangle(cornerRadius: 14))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14)
                                            .stroke(Color.black.opacity(0.06), lineWidth: 0.5)
                                    )
                            }
                            .buttonStyle(.plain)
                            .padding(.horizontal, 16)
                            .padding(.top, 24)
                        }

                        Spacer(minLength: 32)
                    }
                    .padding(.top, 8)
                }
            }
            .navigationTitle(editing == nil ? "Add Destination" : "Edit Destination")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(theme.ink2)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        var dest = editing ?? BucketDestination(country: "", city: "", notes: "")
                        dest.country = country.trimmingCharacters(in: .whitespaces)
                        dest.city    = city.trimmingCharacters(in: .whitespaces)
                        dest.notes   = notes.trimmingCharacters(in: .whitespaces)
                        onSave(dest)
                        dismiss()
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(canSave ? theme.accent : theme.ink3)
                    .disabled(!canSave)
                }
            }
            .confirmationDialog(
                "Remove \(editing?.city ?? "this destination")?",
                isPresented: $showDeleteConfirm,
                titleVisibility: .visible
            ) {
                Button("Remove", role: .destructive) {
                    onDelete?()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private func eyebrow(_ label: String) -> some View {
        Text(label.uppercased())
            .font(.system(size: 11, weight: .bold))
            .tracking(1.0)
            .foregroundStyle(theme.ink3)
            .padding(.horizontal, 22)
            .padding(.top, 22)
            .padding(.bottom, 8)
    }
}

// MARK: - Main list view

struct BucketListView: View {
    @Environment(\.theme) private var theme
    @AppStorage("bucketListJSON") private var json: String = "[]"

    @State private var showingAdd  = false
    @State private var editingItem: BucketDestination? = nil

    // MARK: - Persistence

    private var items: [BucketDestination] {
        guard let data = json.data(using: .utf8),
              let arr  = try? JSONDecoder().decode([BucketDestination].self, from: data)
        else { return [] }
        return arr
    }

    private func save(_ list: [BucketDestination]) {
        json = (try? String(data: JSONEncoder().encode(list), encoding: .utf8)) ?? "[]"
    }

    private func add(_ dest: BucketDestination) {
        var list = items
        list.append(dest)
        save(list)
    }

    private func update(_ dest: BucketDestination) {
        var list = items
        if let idx = list.firstIndex(where: { $0.id == dest.id }) {
            list[idx] = dest
        }
        save(list)
    }

    private func delete(id: String) {
        save(items.filter { $0.id != id })
    }

    // Grouped by country, countries sorted A-Z, cities in insertion order
    private var grouped: [(country: String, destinations: [BucketDestination])] {
        var dict: [String: [BucketDestination]] = [:]
        for item in items { dict[item.country, default: []].append(item) }
        return dict.keys.sorted().map { (country: $0, destinations: dict[$0]!) }
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            theme.bg.ignoresSafeArea()

            if items.isEmpty {
                emptyState
            } else {
                List {
                    ForEach(grouped, id: \.country) { group in
                        Section {
                            ForEach(group.destinations) { dest in
                                destinationRow(dest)
                                    .listRowBackground(theme.surface)
                                    .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                                    .swipeActions(edge: .trailing) {
                                        Button(role: .destructive) {
                                            delete(id: dest.id)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                            }
                        } header: {
                            HStack(spacing: 6) {
                                Image(systemName: "globe")
                                    .font(.system(size: 12))
                                    .foregroundStyle(theme.ink3)
                                Text(group.country.uppercased())
                                    .font(.system(size: 11, weight: .bold))
                                    .tracking(0.8)
                                    .foregroundStyle(theme.ink2)
                                Spacer()
                                Text("\(group.destinations.count) \(group.destinations.count == 1 ? "city" : "cities")")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(theme.ink3)
                            }
                            .textCase(nil)
                        }
                    }
                }
                .scrollContentBackground(.hidden)
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Bucket List")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingAdd = true
                } label: {
                    Image(systemName: "plus")
                        .foregroundStyle(theme.accent)
                }
            }
        }
        .sheet(isPresented: $showingAdd) {
            BucketEditSheet { add($0) }
        }
        .sheet(item: $editingItem) { item in
            BucketEditSheet(
                editing: item,
                onSave:   { update($0) },
                onDelete: { delete(id: item.id) }
            )
        }
    }

    // MARK: - Destination row

    private func destinationRow(_ dest: BucketDestination) -> some View {
        Button { editingItem = dest } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(red: 0.97, green: 0.87, blue: 0.85))
                        .frame(width: 36, height: 36)
                    Image(systemName: "mappin.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(Color(red: 0.69, green: 0.26, blue: 0.18))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(dest.city)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(theme.ink)
                        .kerning(-0.2)
                    if !dest.notes.isEmpty {
                        Text(dest.notes)
                            .font(.system(size: 12.5))
                            .foregroundStyle(theme.ink2)
                            .lineLimit(2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(theme.ink3)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "map")
                .font(.system(size: 44))
                .foregroundStyle(theme.ink3)
            Text("No destinations yet")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(theme.ink)
            Text("The places you'll happen upon next.")
                .font(.system(size: 14))
                .foregroundStyle(theme.ink2)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .offset(y: -40)
    }
}
