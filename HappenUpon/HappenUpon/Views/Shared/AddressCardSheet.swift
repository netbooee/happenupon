import SwiftUI

struct AddressCardSheet: View {
    @Environment(\.theme)   private var theme
    @Environment(\.dismiss) private var dismiss

    let itemTitle: String
    let address:   String

    @State private var showMapChoice = false
    @State private var copyFlash     = false

    private func encode(_ s: String) -> String {
        s.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? s
    }

    private var appleMapsURL: URL? {
        URL(string: "maps://?q=\(encode("\(itemTitle) \(address)"))")
    }

    private var googleMapsURL: URL {
        // Universal link — works even if Google Maps isn't installed (falls back to browser)
        URL(string: "https://maps.google.com/?q=\(encode(address))")!
    }

    var body: some View {
        ZStack {
            theme.bg.ignoresSafeArea()

            VStack(spacing: 0) {
                // Drag handle
                Capsule()
                    .fill(Color.black.opacity(0.12))
                    .frame(width: 36, height: 4)
                    .padding(.top, 10)
                    .padding(.bottom, 20)

                // Header
                HStack {
                    HStack(spacing: 8) {
                        Image(systemName: "map.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(theme.accent)
                        Text("Show driver")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(theme.accent)
                    }
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(theme.ink3)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)

                // Destination name
                VStack(alignment: .leading, spacing: 4) {
                    Text("Destination")
                        .font(.system(size: 11, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(theme.ink3)
                    Text(itemTitle)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(theme.ink)
                        .kerning(-0.3)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.bottom, 16)

                // Big address block
                addressBlock
                    .padding(.horizontal, 16)

                Spacer(minLength: 24)

                // Action buttons
                VStack(spacing: 10) {
                    // Open in Maps — shows choice sheet
                    Button {
                        showMapChoice = true
                    } label: {
                        Label("Open in Maps", systemImage: "map.fill")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(theme.accent, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)

                    // Copy address
                    Button {
                        UIPasteboard.general.string = address
                        withAnimation { copyFlash = true }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            withAnimation { copyFlash = false }
                        }
                    } label: {
                        Label(copyFlash ? "Copied!" : "Copy address",
                              systemImage: copyFlash ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(copyFlash ? theme.accent : theme.ink2)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(theme.surface, in: RoundedRectangle(cornerRadius: 14))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(Color.black.opacity(0.07), lineWidth: 0.5)
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
        }
        .confirmationDialog("Open in Maps", isPresented: $showMapChoice, titleVisibility: .visible) {
            if let appleURL = appleMapsURL {
                Button("Apple Maps") { UIApplication.shared.open(appleURL) }
            }
            Button("Google Maps") { UIApplication.shared.open(googleMapsURL) }
            Button("Cancel", role: .cancel) {}
        }
    }

    // MARK: - Address block

    private var addressBlock: some View {
        let lines = addressLines(from: address)

        return VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(lines.enumerated()), id: \.offset) { idx, line in
                Text(line)
                    .font(.system(
                        size: idx == 0 ? 38 : idx == 1 ? 30 : 22,
                        weight: idx == 0 ? .semibold : .regular
                    ))
                    .foregroundStyle(
                        idx == 0 ? theme.ink :
                        idx == 1 ? theme.ink2 : theme.ink3
                    )
                    .kerning(idx == 0 ? -0.5 : 0)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(20)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.black.opacity(0.06), lineWidth: 0.5)
        )
    }

    /// Splits "123 Main St, New York, NY 10001, USA" into up to 3 display lines.
    private func addressLines(from raw: String) -> [String] {
        let parts = raw.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        switch parts.count {
        case 0: return [raw]
        case 1: return [parts[0]]
        case 2: return [parts[0], parts[1]]
        default:
            // line 1: street, line 2: city+state/postal, line 3: country
            let street  = parts[0]
            let middle  = parts[1..<(parts.count - 1)].joined(separator: ", ")
            let country = parts.last!
            return [street, middle, country]
        }
    }
}
