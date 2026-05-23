import SwiftUI

struct ItineraryItemRow: View {
    let item: ItineraryItem
    @State private var journalThumb: UIImage?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Time column — fixed width so items align
            Group {
                if let time = item.time {
                    Text(time, format: .dateTime.hour().minute())
                        .monospacedDigit()
                } else {
                    Text("–")
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(width: 44, alignment: .trailing)

            Text(item.type.emoji)
                .font(.body)

            VStack(alignment: .leading, spacing: 3) {
                Text(item.title.isEmpty ? item.type.label : item.title)
                    .font(.subheadline)
                    .fontWeight(.medium)

                ForEach(subtitleLines, id: \.self) { line in
                    Text(line)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                if let conf = item.confirmationNumber, !conf.isEmpty {
                    Text("Conf: \(conf)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if let notes = item.notes, !notes.isEmpty {
                    Text(notes)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .italic()
                }
            }

            Spacer(minLength: 0)

            // Journal photo thumbnail
            if item.type == .journal, let thumb = journalThumb {
                Image(uiImage: thumb)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 52, height: 52)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(.vertical, 4)
        .task {
            if item.type == .journal, let filename = item.details["photoFilename"], journalThumb == nil {
                journalThumb = PhotoStore.load(filename)
            }
        }
    }

    private var subtitleLines: [String] {
        switch item.type {
        case .flight:
            var lines: [String] = []
            let o = item.details["origin"] ?? ""
            let d = item.details["destination"] ?? ""
            let fn = item.details["flightNumber"] ?? ""
            if !o.isEmpty || !d.isEmpty { lines.append(([o, "→", d, fn].filter { !$0.isEmpty }).joined(separator: " ")) }
            var seatParts: [String] = []
            if let seat = item.details["seat"], !seat.isEmpty { seatParts.append("Seat \(seat)") }
            if let term = item.details["terminal"], !term.isEmpty { seatParts.append("Terminal \(term)") }
            if !seatParts.isEmpty { lines.append(seatParts.joined(separator: " · ")) }
            return lines
        case .hotel:
            var lines: [String] = []
            let cin  = item.details["checkInDate"]  ?? ""
            let cout = item.details["checkOutDate"] ?? ""
            let cinT = item.details["checkInTime"]  ?? ""
            let coutT = item.details["checkOutTime"] ?? ""
            if !cin.isEmpty || !cout.isEmpty {
                let inPart  = cin.isEmpty  ? "" : "Check-in \(cin)\(cinT.isEmpty ? "" : " \(cinT)")"
                let outPart = cout.isEmpty ? "" : "Check-out \(cout)\(coutT.isEmpty ? "" : " \(coutT)")"
                lines.append([inPart, outPart].filter { !$0.isEmpty }.joined(separator: "  ·  "))
            }
            if let nights = item.details["nights"], !nights.isEmpty { lines.append("\(nights) nights") }
            if let addr = item.details["address"], !addr.isEmpty { lines.append(addr) }
            return lines
        case .car:
            var lines: [String] = []
            if let co = item.details["company"], !co.isEmpty { lines.append(co) }
            if let pl = item.details["pickupLocation"], !pl.isEmpty { lines.append("Pickup: \(pl)") }
            return lines
        case .restaurant:
            var lines: [String] = []
            if let sz = item.details["partySize"], !sz.isEmpty { lines.append("\(sz) guests") }
            if let addr = item.details["address"], !addr.isEmpty { lines.append(addr) }
            return lines
        case .activity:
            return [item.details["location"], item.details["duration"]].compactMap { $0 }.filter { !$0.isEmpty }
        case .transport:
            var lines: [String] = []
            if let tt = item.details["transportType"], !tt.isEmpty { lines.append(tt) }
            let f = item.details["from"] ?? ""; let t = item.details["to"] ?? ""
            if !f.isEmpty || !t.isEmpty { lines.append("\(f) → \(t)") }
            return lines
        case .cruise:
            var lines: [String] = []
            if let ship = item.details["shipName"], !ship.isEmpty { lines.append(ship) }
            if let cabin = item.details["cabin"], !cabin.isEmpty { lines.append("Cabin \(cabin)") }
            return lines
        case .note:
            return [item.details["content"]].compactMap { $0 }.filter { !$0.isEmpty }
        case .place:
            return [item.details["address"]].compactMap { $0 }.filter { !$0.isEmpty }
        case .journal:
            if let content = item.details["content"], !content.isEmpty {
                return [String(content.prefix(100))]
            }
            return []
        }
    }
}
