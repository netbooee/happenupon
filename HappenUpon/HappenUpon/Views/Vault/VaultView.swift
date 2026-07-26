import SwiftUI
import LocalAuthentication

// MARK: - Gate (lock / unlock)

struct VaultView: View {
    @State private var isUnlocked = false

    var body: some View {
        if isUnlocked {
            VaultContentView(onLock: { isUnlocked = false })
        } else {
            VaultLockView(onUnlock: { isUnlocked = true })
        }
    }
}

// MARK: - Lock screen

struct VaultLockView: View {
    @Environment(\.theme) private var theme
    let onUnlock: () -> Void
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            theme.bg.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                VStack(spacing: 20) {
                    // Icon
                    ZStack {
                        RoundedRectangle(cornerRadius: 24)
                            .fill(
                                LinearGradient(
                                    colors: [theme.accent, theme.accent.opacity(0.7)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 80, height: 80)
                        Image(systemName: "lock.fill")
                            .font(.system(size: 34, weight: .medium))
                            .foregroundStyle(.white)
                    }
                    .shadow(color: theme.accent.opacity(0.35), radius: 16, y: 8)

                    VStack(spacing: 8) {
                        Text("HappenUpon Vault")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(theme.ink)
                        Text("Your travel documents are\nprotected with Face ID")
                            .font(.system(size: 15))
                            .foregroundStyle(theme.ink2)
                            .multilineTextAlignment(.center)
                            .lineSpacing(2)
                    }
                }

                Spacer()

                VStack(spacing: 12) {
                    Button { authenticate() } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "faceid")
                                .font(.system(size: 18, weight: .medium))
                            Text("Unlock with Face ID")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(theme.accent, in: Capsule())
                    }
                    .padding(.horizontal, 32)

                    if let error = errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }
                }
                .padding(.bottom, 52)
            }
        }
        .onAppear { authenticate() }
    }

    private func authenticate() {
        let context = LAContext()
        var error: NSError?
        let policy: LAPolicy = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
            ? .deviceOwnerAuthenticationWithBiometrics
            : .deviceOwnerAuthentication

        context.evaluatePolicy(policy, localizedReason: "Access your travel documents") { success, err in
            DispatchQueue.main.async {
                if success {
                    errorMessage = nil
                    onUnlock()
                } else if let err {
                    if (err as NSError).code != LAError.userCancel.rawValue {
                        errorMessage = err.localizedDescription
                    }
                }
            }
        }
    }
}

// MARK: - Authenticated content

struct VaultContentView: View {
    @Environment(VaultStore.self) private var store
    @Environment(\.theme) private var theme
    let onLock: () -> Void

    @State private var showingAddPassport  = false
    @State private var showingAddLoyalty   = false
    @State private var addLoyaltyCategory: LoyaltyCategory = .airline
    @State private var showingAddContact   = false
    @State private var showingAddKTN       = false
    @State private var editingPassport:    Passport?
    @State private var editingLoyalty:     LoyaltyProgram?
    @State private var editingContact:     EmergencyContact?
    @State private var editingKTN:         KnownTravelerEntry?
    @State private var showingIdentityEdit = false

    // MARK: - Body

    var body: some View {
        @Bindable var store = store
        ZStack {
            theme.bg.ignoresSafeArea()

            ScrollView {
                LazyVStack(spacing: 0, pinnedViews: []) {
                    // Nav title row
                    navBar

                    // Security strip
                    securityStrip
                        .padding(.bottom, 20)

                    // Identity cards
                    sectionEyebrow("IDENTITY", action: "Edit") { showingIdentityEdit = true }
                    identityCards
                        .padding(.bottom, 20)

                    // Airline programs
                    loyaltyGroupSection(
                        category: .airline,
                        header: "AIRLINE MILES"
                    )

                    // Hotel programs
                    loyaltyGroupSection(
                        category: .hotel,
                        header: "HOTELS"
                    )

                    // Car rental programs
                    loyaltyGroupSection(
                        category: .carRental,
                        header: "CAR RENTAL"
                    )

                    // Other programs (if any)
                    let otherPrograms = store.vault.loyaltyPrograms.filter { $0.category == .other }
                    if !otherPrograms.isEmpty {
                        loyaltyGroupSection(category: .other, header: "OTHER PROGRAMS")
                    }

                    // Emergency contacts
                    sectionEyebrow("EMERGENCY CONTACTS", action: "Add") { showingAddContact = true }
                    contactsCard
                        .padding(.bottom, 20)

                    Spacer(minLength: 40)
                }
                .padding(.top, 0)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in
            onLock()
        }
        // Identity editing sheet (for KTN/passport management)
        .sheet(isPresented: $showingIdentityEdit) {
            IdentityEditSheet()
        }
        .sheet(isPresented: $showingAddKTN)      { KTNFormView(entry: nil) }
        .sheet(item: $editingKTN)                { KTNFormView(entry: $0) }
        .sheet(isPresented: $showingAddPassport) { PassportFormView(passport: nil) }
        .sheet(item: $editingPassport)           { PassportFormView(passport: $0) }
        .sheet(isPresented: $showingAddLoyalty) {
            LoyaltyFormView(program: nil, defaultCategory: addLoyaltyCategory)
        }
        .sheet(item: $editingLoyalty)  { LoyaltyFormView(program: $0) }
        .sheet(isPresented: $showingAddContact) { ContactFormView(contact: nil) }
        .sheet(item: $editingContact)  { ContactFormView(contact: $0) }
    }

    // MARK: - Nav bar

    private var navBar: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Vault")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(theme.ink)
            Spacer()
            HStack(spacing: 8) {
                Circle()
                    .fill(theme.surfaceAlt)
                    .frame(width: 36, height: 36)
                    .overlay {
                        Image(systemName: "faceid")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(theme.ink2)
                    }
                Menu {
                    Button("Add Known Traveler #")  { showingAddKTN = true }
                    Button("Add Passport")          { showingAddPassport = true }
                    Button("Add Loyalty Program")   { showingAddLoyalty = true }
                    Button("Add Emergency Contact") { showingAddContact = true }
                } label: {
                    Circle()
                        .fill(theme.surfaceAlt)
                        .frame(width: 36, height: 36)
                        .overlay {
                            Image(systemName: "plus")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(theme.ink2)
                        }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 20)
        .padding(.bottom, 12)
    }

    // MARK: - Security strip

    private var securityStrip: some View {
        HStack(spacing: 10) {
            Image(systemName: "lock.fill")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(theme.ink2)
            Text("Encrypted in iCloud Keychain · unlocked with Face ID")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(theme.ink2)
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(theme.surfaceAlt, in: RoundedRectangle(cornerRadius: 14))
        .padding(.horizontal, 16)
    }

    // MARK: - Identity cards

    private var identityCards: some View {
        @Bindable var store = store
        return VStack(spacing: 10) {
            // Passports
            ForEach(store.vault.passports) { passport in
                PassportIdCard(passport: passport)
                    .onTapGesture { editingPassport = passport }
            }
            if store.vault.passports.isEmpty {
                emptyIdCard(
                    gradient: LinearGradient(colors: [Color(hex: "#2A3D5C"), Color(hex: "#4A6DA8")], startPoint: .topLeading, endPoint: .bottomTrailing),
                    icon: "person.text.rectangle.fill",
                    title: "Add Passport",
                    subtitle: "Tap Edit to add your passport",
                    meta: "— —"
                )
                .onTapGesture { showingPassportAddFromEyebrow() }
            }

            // KTN entries
            ForEach(store.vault.knownTravelerEntries) { entry in
                KTNIdCard(entry: entry)
                    .onTapGesture { editingKTN = entry }
            }
            if store.vault.knownTravelerEntries.isEmpty {
                emptyIdCard(
                    gradient: LinearGradient(colors: [Color(hex: "#6A4A8E"), Color(hex: "#A47EC9")], startPoint: .topLeading, endPoint: .bottomTrailing),
                    icon: "checkmark.shield.fill",
                    title: "TSA PreCheck / Global Entry",
                    subtitle: "Tap Edit to add your KTN",
                    meta: "— —"
                )
                .onTapGesture { showingAddKTN = true }
            }

            // Redress number row (if set)
            if !store.vault.redressNumber.trimmingCharacters(in: .whitespaces).isEmpty {
                redressCard(number: store.vault.redressNumber)
            }
        }
        .padding(.horizontal, 16)
    }

    private func showingPassportAddFromEyebrow() { showingAddPassport = true }

    private func emptyIdCard(gradient: LinearGradient, icon: String, title: String, subtitle: String, meta: String) -> some View {
        ZStack(alignment: .topTrailing) {
            // Decorative circle
            Circle()
                .fill(Color.white.opacity(0.08))
                .frame(width: 140, height: 140)
                .offset(x: 30, y: -30)

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.white.opacity(0.18))
                        .frame(width: 30, height: 30)
                        .overlay {
                            Image(systemName: icon)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(.white)
                        }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                        Text(subtitle)
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white.opacity(0.55))
                }
                Text(meta)
                    .font(.system(size: 18, weight: .semibold).monospacedDigit())
                    .tracking(1)
                    .foregroundStyle(.white.opacity(0.5))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .background(gradient)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.12), radius: 10, y: 6)
    }

    private func redressCard(number: String) -> some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 8)
                .fill(theme.surfaceAlt)
                .frame(width: 36, height: 36)
                .overlay {
                    Image(systemName: "number.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(theme.accent)
                }
            VStack(alignment: .leading, spacing: 2) {
                Text("Redress Number")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(theme.ink)
                Text(number)
                    .font(.system(size: 12).monospacedDigit())
                    .foregroundStyle(theme.ink2)
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(theme.divider, lineWidth: 0.5))
    }

    // MARK: - Loyalty sections

    @ViewBuilder
    private func loyaltyGroupSection(category: LoyaltyCategory, header: String) -> some View {
        let programs = store.vault.loyaltyPrograms.filter { $0.category == category }

        sectionEyebrow(header, action: "Add") {
            addLoyaltyCategory = category
            showingAddLoyalty = true
        }

        if !programs.isEmpty {
            VStack(spacing: 0) {
                ForEach(Array(programs.enumerated()), id: \.element.id) { idx, program in
                    ProgramRow(program: program)
                        .contentShape(Rectangle())
                        .onTapGesture { editingLoyalty = program }
                        .contextMenu {
                            Button(role: .destructive) {
                                withAnimation {
                                    store.vault.loyaltyPrograms.removeAll { $0.id == program.id }
                                    store.save()
                                }
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }

                    if idx < programs.count - 1 {
                        Divider().padding(.leading, 62)
                    }
                }
            }
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(theme.divider, lineWidth: 0.5))
            .padding(.horizontal, 16)
            .padding(.bottom, 20)
        } else {
            // Empty state row
            Button {
                addLoyaltyCategory = category
                showingAddLoyalty = true
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(theme.accent)
                    Text("Add \(category.label) Program")
                        .font(.system(size: 15))
                        .foregroundStyle(theme.accent)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
            }
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(theme.divider, lineWidth: 0.5))
            .padding(.horizontal, 16)
            .padding(.bottom, 20)
        }
    }

    // MARK: - Contacts card

    private var contactsCard: some View {
        VStack(spacing: 0) {
            ForEach(Array(store.vault.emergencyContacts.enumerated()), id: \.element.id) { idx, contact in
                ContactRow2(contact: contact)
                    .contentShape(Rectangle())
                    .onTapGesture { editingContact = contact }
                    .contextMenu {
                        Button(role: .destructive) {
                            withAnimation {
                                store.vault.emergencyContacts.removeAll { $0.id == contact.id }
                                store.save()
                            }
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }

                if idx < store.vault.emergencyContacts.count - 1 {
                    Divider().padding(.leading, 62)
                }
            }

            if !store.vault.emergencyContacts.isEmpty {
                Divider().padding(.leading, 62)
            }

            Button { showingAddContact = true } label: {
                HStack(spacing: 10) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(theme.accent)
                    Text("Add Emergency Contact")
                        .font(.system(size: 15))
                        .foregroundStyle(theme.accent)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
            }
        }
        .background(theme.surface, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(theme.divider, lineWidth: 0.5))
        .padding(.horizontal, 16)
    }

    // MARK: - Eyebrow helper

    private func sectionEyebrow(_ text: String, action: String? = nil, onAction: (() -> Void)? = nil) -> some View {
        HStack {
            Text(text)
                .font(.system(size: 11, weight: .bold))
                .tracking(1.2)
                .foregroundStyle(theme.ink3)
            Spacer()
            if let action, let onAction {
                Button(action: onAction) {
                    Text(action)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(theme.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(theme.accent.opacity(0.1), in: Capsule())
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 8)
    }
}

// MARK: - Identity edit sheet

struct IdentityEditSheet: View {
    @Environment(VaultStore.self) private var store
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss

    @State private var showingAddKTN       = false
    @State private var showingAddPassport  = false
    @State private var editingKTN:      KnownTravelerEntry?
    @State private var editingPassport: Passport?

    var body: some View {
        @Bindable var store = store
        NavigationStack {
            List {
                Section("Known Traveler Numbers") {
                    ForEach(store.vault.knownTravelerEntries) { entry in
                        Button { editingKTN = entry } label: {
                            HStack {
                                Text(entry.type.emoji + " " + entry.type.label)
                                    .foregroundStyle(theme.ink)
                                Spacer()
                                if let exp = entry.expiryDate {
                                    Text("Exp \(exp, format: .dateTime.month(.abbreviated).year())")
                                        .font(.caption)
                                        .foregroundStyle(exp < Date() ? .red : theme.ink2)
                                }
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(theme.ink3)
                            }
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                store.vault.knownTravelerEntries.removeAll { $0.id == entry.id }
                                store.save()
                            } label: { Label("Delete", systemImage: "trash") }
                        }
                    }
                    Button { showingAddKTN = true } label: {
                        Label("Add Known Traveler #", systemImage: "plus.circle")
                    }
                }

                Section("Passports & Travel Docs") {
                    ForEach(store.vault.passports) { passport in
                        Button { editingPassport = passport } label: {
                            HStack {
                                Text(passport.country.isEmpty ? "Passport" : passport.country)
                                    .foregroundStyle(theme.ink)
                                Spacer()
                                Text("Exp \(passport.expiryDate, format: .dateTime.month(.abbreviated).year())")
                                    .font(.caption)
                                    .foregroundStyle(passport.expiryDate < Date() ? .red : theme.ink2)
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(theme.ink3)
                            }
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                store.vault.passports.removeAll { $0.id == passport.id }
                                store.save()
                            } label: { Label("Delete", systemImage: "trash") }
                        }
                    }
                    Button { showingAddPassport = true } label: {
                        Label("Add Passport", systemImage: "plus.circle")
                    }

                    HStack {
                        Label("Redress Number", systemImage: "number.circle")
                        Spacer()
                        TextField("Optional", text: $store.vault.redressNumber)
                            .multilineTextAlignment(.trailing)
                            .foregroundStyle(theme.ink2)
                            .autocorrectionDisabled()
                            .onChange(of: store.vault.redressNumber) { _, _ in store.save() }
                    }
                }
            }
            .navigationTitle("Identity Documents")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .sheet(isPresented: $showingAddKTN)      { KTNFormView(entry: nil) }
        .sheet(item: $editingKTN)                { KTNFormView(entry: $0) }
        .sheet(isPresented: $showingAddPassport) { PassportFormView(passport: nil) }
        .sheet(item: $editingPassport)           { PassportFormView(passport: $0) }
    }
}

// MARK: - ID Card views

struct PassportIdCard: View {
    let passport: Passport

    private let gradient = LinearGradient(
        colors: [Color(hex: "#2A3D5C"), Color(hex: "#4A6DA8")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Circle()
                .fill(Color.white.opacity(0.08))
                .frame(width: 140, height: 140)
                .offset(x: 30, y: -30)

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.white.opacity(0.18))
                        .frame(width: 30, height: 30)
                        .overlay {
                            Image(systemName: "person.text.rectangle.fill")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(.white)
                        }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(passport.country.isEmpty ? "Passport" : "\(passport.country) Passport")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                        Text("Exp \(passport.expiryDate, format: .dateTime.month(.abbreviated).day().year())")
                            .font(.system(size: 11))
                            .foregroundStyle(
                                passport.expiryDate < Date()
                                    ? Color.red.opacity(0.9)
                                    : Color.white.opacity(0.7)
                            )
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white.opacity(0.55))
                }

                Text(passport.number.isEmpty ? "— —" : "# \(passport.number)")
                    .font(.system(size: 18, weight: .semibold).monospacedDigit())
                    .tracking(1)
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .background(gradient)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.12), radius: 10, y: 6)
    }
}

struct KTNIdCard: View {
    let entry: KnownTravelerEntry

    private var gradient: LinearGradient {
        switch entry.type {
        case .globalEntry:
            return LinearGradient(
                colors: [Color(hex: "#1F5040"), Color(hex: "#4A8E73")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        case .nexus:
            return LinearGradient(
                colors: [Color(hex: "#5A3020"), Color(hex: "#A05030")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        case .sentri:
            return LinearGradient(
                colors: [Color(hex: "#1A3A5F"), Color(hex: "#2E6B9E")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        default: // tsaPreCheck
            return LinearGradient(
                colors: [Color(hex: "#6A4A8E"), Color(hex: "#A47EC9")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        }
    }

    private var icon: String {
        switch entry.type {
        case .globalEntry: return "globe.americas.fill"
        case .nexus:       return "leaf.fill"
        case .sentri:      return "shield.lefthalf.filled"
        default:           return "checkmark.shield.fill"
        }
    }

    private var subtitle: String {
        if let exp = entry.expiryDate {
            let fmt = DateFormatter()
            fmt.dateFormat = "MMM yyyy"
            return "Valid through \(fmt.string(from: exp))"
        }
        return "No expiry set"
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Circle()
                .fill(Color.white.opacity(0.08))
                .frame(width: 140, height: 140)
                .offset(x: 30, y: -30)

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.white.opacity(0.18))
                        .frame(width: 30, height: 30)
                        .overlay {
                            Image(systemName: icon)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(.white)
                        }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.type.label)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                        Text(subtitle)
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white.opacity(0.55))
                }

                Text(entry.number.isEmpty ? "— —" : entry.number)
                    .font(.system(size: 18, weight: .semibold).monospacedDigit())
                    .tracking(1)
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .background(gradient)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.12), radius: 10, y: 6)
    }
}

// MARK: - Row views

struct ProgramRow: View {
    @Environment(\.theme) private var theme
    let program: LoyaltyProgram

    /// First 2–3 uppercase initials from program name
    private var initials: String {
        let words = program.programName
            .components(separatedBy: .whitespaces)
            .filter { !$0.isEmpty }
        if words.count >= 2 {
            return String(words[0].prefix(1) + words[1].prefix(1)).uppercased()
        }
        return String(program.programName.prefix(2)).uppercased()
    }

    private var detailLine: String {
        var parts: [String] = []
        if !program.tier.isEmpty { parts.append(program.tier) }
        if !program.memberNumber.isEmpty {
            parts.append(program.memberNumber)
        }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 12) {
            // Monogram chip
            RoundedRectangle(cornerRadius: 9)
                .fill(theme.surfaceAlt)
                .frame(width: 36, height: 36)
                .overlay {
                    Text(initials)
                        .font(.system(size: 12, weight: .bold))
                        .tracking(0.2)
                        .foregroundStyle(theme.ink)
                }

            VStack(alignment: .leading, spacing: 2) {
                Text(program.programName)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(theme.ink)
                    .lineLimit(1)
                if !detailLine.isEmpty {
                    Text(detailLine)
                        .font(.system(size: 12))
                        .foregroundStyle(theme.ink2)
                }
            }

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(theme.ink3)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }
}

struct ContactRow2: View {
    @Environment(\.theme) private var theme
    let contact: EmergencyContact

    private var detailLine: String {
        var parts: [String] = []
        if !contact.relationship.isEmpty { parts.append(contact.relationship) }
        if !contact.phone.isEmpty        { parts.append(contact.phone) }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 12) {
            // Circle avatar
            Circle()
                .fill(theme.surfaceAlt)
                .frame(width: 36, height: 36)
                .overlay {
                    Image(systemName: "person.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(theme.ink2)
                }

            VStack(alignment: .leading, spacing: 2) {
                Text(contact.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(theme.ink)
                if !detailLine.isEmpty {
                    Text(detailLine)
                        .font(.system(size: 12))
                        .foregroundStyle(theme.ink2)
                }
            }

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(theme.ink3)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }
}

// MARK: - Forms (unchanged)

struct KTNFormView: View {
    @Environment(VaultStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let entry: KnownTravelerEntry?
    @State private var type: KTNType = .tsaPreCheck
    @State private var number: String = ""
    @State private var hasExpiry: Bool = false
    @State private var expiryDate: Date = Calendar.current.date(byAdding: .year, value: 5, to: Date()) ?? Date()

    init(entry: KnownTravelerEntry?) {
        self.entry = entry
        if let e = entry {
            _type       = State(initialValue: e.type)
            _number     = State(initialValue: e.number)
            _hasExpiry  = State(initialValue: e.expiryDate != nil)
            _expiryDate = State(initialValue: e.expiryDate ?? Calendar.current.date(byAdding: .year, value: 5, to: Date()) ?? Date())
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Program", selection: $type) {
                        ForEach(KTNType.allCases, id: \.self) { t in
                            Text("\(t.emoji) \(t.label)").tag(t)
                        }
                    }
                    TextField("Known Traveler Number", text: $number)
                        .autocorrectionDisabled()
                        .autocapitalization(.allCharacters)
                }
                Section {
                    Toggle("Has Expiration Date", isOn: $hasExpiry)
                    if hasExpiry {
                        DatePicker("Expiry date", selection: $expiryDate, displayedComponents: .date)
                    }
                }
            }
            .navigationTitle(entry == nil ? "Add Known Traveler #" : "Edit Known Traveler #")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }.disabled(number.isEmpty)
                }
            }
        }
    }

    private func save() {
        var e = entry ?? KnownTravelerEntry()
        e.type       = type
        e.number     = number
        e.expiryDate = hasExpiry ? expiryDate : nil
        if entry == nil {
            store.vault.knownTravelerEntries.append(e)
        } else {
            store.vault.knownTravelerEntries = store.vault.knownTravelerEntries.map { $0.id == e.id ? e : $0 }
        }
        store.save()
        dismiss()
    }
}

struct PassportFormView: View {
    @Environment(VaultStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let passport: Passport?
    @State private var country = ""
    @State private var number = ""
    @State private var issued = Date()
    @State private var expiry = Calendar.current.date(byAdding: .year, value: 10, to: Date()) ?? Date()

    init(passport: Passport?) {
        self.passport = passport
        if let p = passport {
            _country = State(initialValue: p.country)
            _number  = State(initialValue: p.number)
            _issued  = State(initialValue: p.issuedDate)
            _expiry  = State(initialValue: p.expiryDate)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Country (e.g. United States)", text: $country)
                    TextField("Passport number", text: $number).autocorrectionDisabled()
                }
                Section {
                    DatePicker("Issue date",  selection: $issued, displayedComponents: .date)
                    DatePicker("Expiry date", selection: $expiry, displayedComponents: .date)
                }
            }
            .navigationTitle(passport == nil ? "Add Passport" : "Edit Passport")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }.disabled(number.isEmpty)
                }
            }
        }
    }

    private func save() {
        var p = passport ?? Passport()
        p.country    = country
        p.number     = number
        p.issuedDate = issued
        p.expiryDate = expiry
        if passport == nil {
            store.vault.passports.append(p)
        } else {
            store.vault.passports = store.vault.passports.map { $0.id == p.id ? p : $0 }
        }
        store.save()
        dismiss()
    }
}

struct LoyaltyFormView: View {
    @Environment(VaultStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let program: LoyaltyProgram?
    @State private var category: LoyaltyCategory
    @State private var programName = ""
    @State private var memberNumber = ""
    @State private var tier = ""

    init(program: LoyaltyProgram?, defaultCategory: LoyaltyCategory = .airline) {
        self.program = program
        if let p = program {
            _category     = State(initialValue: p.category)
            _programName  = State(initialValue: p.programName)
            _memberNumber = State(initialValue: p.memberNumber)
            _tier         = State(initialValue: p.tier)
        } else {
            _category = State(initialValue: defaultCategory)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Category", selection: $category) {
                        ForEach(LoyaltyCategory.allCases, id: \.self) {
                            Text($0.label).tag($0)
                        }
                    }
                    TextField("Program name (e.g. Delta SkyMiles)", text: $programName)
                    TextField("Member number", text: $memberNumber).autocorrectionDisabled()
                    TextField("Tier / status (optional)", text: $tier)
                }
            }
            .navigationTitle(program == nil ? "Add Program" : "Edit Program")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }.disabled(programName.isEmpty || memberNumber.isEmpty)
                }
            }
        }
    }

    private func save() {
        var p = program ?? LoyaltyProgram()
        p.category     = category
        p.programName  = programName
        p.memberNumber = memberNumber
        p.tier         = tier
        if program == nil {
            store.vault.loyaltyPrograms.append(p)
        } else {
            store.vault.loyaltyPrograms = store.vault.loyaltyPrograms.map { $0.id == p.id ? p : $0 }
        }
        store.save()
        dismiss()
    }
}

struct ContactFormView: View {
    @Environment(VaultStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let contact: EmergencyContact?
    @State private var name = ""
    @State private var relationship = ""
    @State private var phone = ""
    @State private var email = ""

    init(contact: EmergencyContact?) {
        self.contact = contact
        if let c = contact {
            _name         = State(initialValue: c.name)
            _relationship = State(initialValue: c.relationship)
            _phone        = State(initialValue: c.phone)
            _email        = State(initialValue: c.email)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Full name", text: $name)
                    TextField("Relationship (e.g. Spouse)", text: $relationship)
                }
                Section {
                    TextField("Phone number", text: $phone).keyboardType(.phonePad)
                    TextField("Email (optional)", text: $email).keyboardType(.emailAddress).autocorrectionDisabled()
                }
            }
            .navigationTitle(contact == nil ? "Add Contact" : "Edit Contact")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }.disabled(name.isEmpty || phone.isEmpty)
                }
            }
        }
    }

    private func save() {
        var c = contact ?? EmergencyContact()
        c.name         = name
        c.relationship = relationship
        c.phone        = phone
        c.email        = email
        if contact == nil {
            store.vault.emergencyContacts.append(c)
        } else {
            store.vault.emergencyContacts = store.vault.emergencyContacts.map { $0.id == c.id ? c : $0 }
        }
        store.save()
        dismiss()
    }
}
