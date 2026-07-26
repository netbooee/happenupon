import SwiftUI
import UIKit

struct ExportView: View {
    let trip: Trip
    @Environment(VaultStore.self) private var vaultStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme

    @State private var includeConfirmations = true
    @State private var includeAddresses = true
    @State private var includeLoyaltyNumbers = false
    @State private var includeEmergencyContacts = false
    @State private var isGenerating = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Include in PDF") {
                    Toggle("Confirmation numbers", isOn: $includeConfirmations)
                    Toggle("Hotel & venue addresses", isOn: $includeAddresses)
                    Toggle("Loyalty program numbers", isOn: $includeLoyaltyNumbers)
                    Toggle("Emergency contacts", isOn: $includeEmergencyContacts)
                }

                Section {
                    Text("Loyalty numbers and emergency contacts are off by default — safe to share with travel companions.")
                        .font(.caption)
                        .foregroundStyle(theme.ink2)
                }

                Section {
                    Button {
                        generatePDFAndShare()
                    } label: {
                        if isGenerating {
                            HStack {
                                ProgressView().padding(.trailing, 4)
                                Text("Generating…")
                            }
                            .frame(maxWidth: .infinity)
                        } else {
                            Label("Share PDF", systemImage: "doc.richtext")
                                .frame(maxWidth: .infinity)
                                .fontWeight(.semibold)
                        }
                    }
                    .disabled(isGenerating)
                }

                Section("Backup") {
                    Button {
                        exportBackupJSON()
                    } label: {
                        Label("Export Backup (.json)", systemImage: "arrow.down.doc")
                            .frame(maxWidth: .infinity)
                    }
                    Text("Save a full backup of this trip that can be re-imported into HappenUpon later.")
                        .font(.caption)
                        .foregroundStyle(theme.ink2)
                }
            }
            .scrollContentBackground(.hidden)
            .background(theme.bg)
            .navigationTitle("Export \(trip.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    // MARK: - PDF

    private func generatePDFAndShare() {
        isGenerating = true
        DispatchQueue.global(qos: .userInitiated).async {
            let options = ExportOptions(
                includeConfirmations: includeConfirmations,
                includeAddresses: includeAddresses,
                includeLoyaltyNumbers: includeLoyaltyNumbers,
                includeEmergencyContacts: includeEmergencyContacts
            )
            let vaultData = (includeLoyaltyNumbers || includeEmergencyContacts) ? vaultStore.vault : nil
            let data = TripPDFGenerator(trip: trip, options: options, vault: vaultData).generate()

            let filename = trip.name.replacingOccurrences(of: " ", with: "_") + ".pdf"
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
            try? data.write(to: url)

            DispatchQueue.main.async {
                isGenerating = false
                presentShareSheet(for: url)
            }
        }
    }

    // MARK: - JSON backup

    private func exportBackupJSON() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .prettyPrinted
        guard let data = try? encoder.encode(TripExport(trip: trip)) else { return }

        let safeName = trip.name
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
        let filename = "\(safeName)_backup.json"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        guard (try? data.write(to: url)) != nil else { return }

        presentShareSheet(for: url)
    }

    // MARK: - Imperative UIKit presentation (avoids nested-sheet delays)

    private func presentShareSheet(for url: URL) {
        let ac = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        guard
            let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
            let root  = scene.windows.first?.rootViewController
        else { return }

        // Walk to the topmost presented controller (ExportView's sheet host)
        var top = root
        while let presented = top.presentedViewController { top = presented }
        top.present(ac, animated: true)
    }
}
