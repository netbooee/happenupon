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
    let onUnlock: () -> Void
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "lock.fill")
                .font(.system(size: 64))
                .foregroundStyle(.secondary)
            VStack(spacing: 8) {
                Text("HappenUpon Vault")
                    .font(.title2).fontWeight(.bold)
                Text("Your travel documents are protected")
                    .font(.subheadline).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            Spacer()
            VStack(spacing: 12) {
                Button {
                    authenticate()
                } label: {
                    Label("Use Face ID / Touch ID", systemImage: "faceid")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                if let error = errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 48)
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
                    // Ignore user-cancel errors (code -2)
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
    let onLock: () -> Void

    @State private var showingAddPassport = false
    @State private var showingAddLoyalty = false
    @State private var addLoyaltyCategory: LoyaltyCategory = .airline
    @State private var showingAddContact = false
    @State private var showingAddKTN = false
    @State private var editingPassport: Passport?
    @State private var editingLoyalty: LoyaltyProgram?
    @State private var editingContact: EmergencyContact?
    @State private var editingKTN: KnownTravelerEntry?

    var body: some View {
        @Bindable var store = store
        NavigationStack {
            List {
                ktnSection
                passportSection
                loyaltySection(category: .airline,   header: "Airline Miles")
                loyaltySection(category: .hotel,     header: "Hotels")
                loyaltySection(category: .carRental, header: "Car Rental")
                loyaltySection(category: .other,     header: "Other Programs")
                contactsSection
            }
            .navigationTitle("My Vault")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Add Known Traveler #") { showingAddKTN = true }
                        Button("Add Passport") { showingAddPassport = true }
                        Button("Add Loyalty Program") { showingAddLoyalty = true }
                        Button("Add Emergency Contact") { showingAddContact = true }
                    } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $showingAddKTN) { KTNFormView(entry: nil) }
            .sheet(item: $editingKTN) { KTNFormView(entry: $0) }
            .sheet(isPresented: $showingAddPassport) { PassportFormView(passport: nil) }
            .sheet(item: $editingPassport) { PassportFormView(passport: $0) }
            .sheet(isPresented: $showingAddLoyalty) { LoyaltyFormView(program: nil, defaultCategory: addLoyaltyCategory) }
            .sheet(item: $editingLoyalty) { LoyaltyFormView(program: $0) }
            .sheet(isPresented: $showingAddContact) { ContactFormView(contact: nil) }
            .sheet(item: $editingContact) { ContactFormView(contact: $0) }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in
            onLock()
        }
    }

    // MARK: Identity

    private var ktnSection: some View {
        @Bindable var store = store
        return Section("Known Traveler Numbers") {
            ForEach(store.vault.knownTravelerEntries) { entry in
                KTNRow(entry: entry)
                    .contentShape(Rectangle())
                    .onTapGesture { editingKTN = entry }
                    .swipeActions { deleteButton { store.vault.knownTravelerEntries.removeAll { $0.id == entry.id }; store.save() } }
            }
            Button {
                showingAddKTN = true
            } label: {
                Label("Add Known Traveler #", systemImage: "plus.circle")
                    .foregroundStyle(Color.accentColor)
            }
        }
    }

    private var passportSection: some View {
        @Bindable var store = store
        return Section("Passports & Travel Docs") {
            ForEach(store.vault.passports) { passport in
                PassportRow(passport: passport)
                    .contentShape(Rectangle())
                    .onTapGesture { editingPassport = passport }
                    .swipeActions { deleteButton { store.vault.passports.removeAll { $0.id == passport.id }; store.save() } }
            }
            Button {
                showingAddPassport = true
            } label: {
                Label("Add Passport", systemImage: "plus.circle")
                    .foregroundStyle(Color.accentColor)
            }
            HStack {
                Label("Redress Number", systemImage: "number.circle")
                Spacer()
                TextField("Optional", text: $store.vault.redressNumber)
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(.secondary)
                    .autocorrectionDisabled()
                    .onChange(of: store.vault.redressNumber) { _, _ in store.save() }
            }
        }
    }

    // MARK: Loyalty

    private func loyaltySection(category: LoyaltyCategory, header: String) -> some View {
        let programs = store.vault.loyaltyPrograms.filter { $0.category == category }
        return Section(header: Text(header)) {
            ForEach(programs) { program in
                LoyaltyRow(program: program)
                    .contentShape(Rectangle())
                    .onTapGesture { editingLoyalty = program }
                    .swipeActions { deleteButton { store.vault.loyaltyPrograms.removeAll { $0.id == program.id }; store.save() } }
            }
            Button {
                addLoyaltyCategory = category
                showingAddLoyalty = true
            } label: {
                Label("Add \(category.label) Program", systemImage: "plus.circle")
                    .foregroundStyle(Color.accentColor)
            }
        }
    }

    // MARK: Contacts

    private var contactsSection: some View {
        Section("Emergency Contacts") {
            ForEach(store.vault.emergencyContacts) { contact in
                ContactRow(contact: contact)
                    .contentShape(Rectangle())
                    .onTapGesture { editingContact = contact }
                    .swipeActions { deleteButton { store.vault.emergencyContacts.removeAll { $0.id == contact.id }; store.save() } }
            }
            Button {
                showingAddContact = true
            } label: {
                Label("Add Contact", systemImage: "plus.circle")
                    .foregroundStyle(Color.accentColor)
            }
        }
    }

    private func deleteButton(action: @escaping () -> Void) -> some View {
        Button(role: .destructive, action: action) {
            Label("Delete", systemImage: "trash")
        }
    }
}

// MARK: - Row views

struct KTNRow: View {
    let entry: KnownTravelerEntry
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(entry.type.emoji)
                Text(entry.type.label).fontWeight(.medium)
                Spacer()
                if let expiry = entry.expiryDate {
                    Text("Exp: \(expiry, format: .dateTime.month(.abbreviated).year())")
                        .font(.caption)
                        .foregroundStyle(expiry < Date() ? .red : .secondary)
                }
            }
            Text(entry.number).font(.caption).foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

struct PassportRow: View {
    let passport: Passport
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(passport.country.isEmpty ? "Passport" : passport.country)
                .fontWeight(.medium)
            HStack {
                Text("#\(passport.number)").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text("Exp: \(passport.expiryDate, format: .dateTime.month(.abbreviated).year())")
                    .font(.caption).foregroundStyle(passport.expiryDate < Date() ? .red : .secondary)
            }
        }
        .padding(.vertical, 2)
    }
}

struct LoyaltyRow: View {
    let program: LoyaltyProgram
    var body: some View {
        HStack {
            Text(program.category.emoji).font(.title3)
            VStack(alignment: .leading, spacing: 2) {
                Text(program.programName).fontWeight(.medium)
                Text("#\(program.memberNumber)").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if !program.tier.isEmpty {
                Text(program.tier).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

struct ContactRow: View {
    let contact: EmergencyContact
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(contact.name).fontWeight(.medium)
                Spacer()
                Text(contact.relationship).font(.caption).foregroundStyle(.secondary)
            }
            Text(contact.phone).font(.caption).foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Forms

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
