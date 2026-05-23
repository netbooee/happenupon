import UIKit

struct ExportOptions {
    var includeConfirmations = true
    var includeAddresses = true
    var includeLoyaltyNumbers = false
    var includeEmergencyContacts = false
}

final class TripPDFGenerator {
    let trip: Trip
    let options: ExportOptions
    let vault: TravelerVault?

    private let pageW:   CGFloat = 612
    private let pageH:   CGFloat = 792
    private let margin:  CGFloat = 52
    private let timeCol: CGFloat = 52   // width reserved for the time column
    private var contentX: CGFloat { margin + timeCol }
    private var contentW: CGFloat { pageW - contentX - margin }

    private var y: CGFloat = 0
    private weak var ctx: UIGraphicsPDFRendererContext?

    init(trip: Trip, options: ExportOptions, vault: TravelerVault? = nil) {
        self.trip    = trip
        self.options = options
        self.vault   = vault
    }

    func generate() -> Data {
        let renderer = UIGraphicsPDFRenderer(
            bounds: CGRect(x: 0, y: 0, width: pageW, height: pageH)
        )
        return renderer.pdfData { context in
            self.ctx = context
            self.newPage()
            self.drawHeader()
            for (i, day) in self.trip.sortedDays.enumerated() {
                self.drawDay(day, number: i + 1)
            }
            if self.options.includeEmergencyContacts,
               let contacts = self.vault?.emergencyContacts, !contacts.isEmpty {
                self.drawContacts(contacts)
            }
        }
    }

    // MARK: - Page management

    private func newPage() {
        ctx?.beginPage()
        y = margin
    }

    /// Starts a new page if `needed` points won't fit before the bottom margin.
    private func space(_ needed: CGFloat) {
        if y + needed > pageH - margin { newPage() }
    }

    // MARK: - Header

    private func drawHeader() {
        drawText("HAPPENUPON", x: margin, width: pageW - margin * 2,
                 size: 9, weight: .semibold, color: .systemGray)
        y += 18

        drawText("\(trip.emoji)  \(trip.name)", x: margin, width: pageW - margin * 2,
                 size: 24, weight: .bold, color: .label)
        y += 34

        let fmt = DateIntervalFormatter()
        fmt.dateStyle = .long; fmt.timeStyle = .none
        drawText(fmt.string(from: trip.startDate, to: trip.endDate),
                 x: margin, width: pageW - margin * 2,
                 size: 13, color: .systemGray)
        y += 26

        rule(); y += 18
    }

    // MARK: - Day

    private func drawDay(_ day: TripDay, number: Int) {
        space(56)

        let cal      = Calendar.current
        let weekday  = cal.weekdaySymbols[cal.component(.weekday, from: day.date) - 1].uppercased()
        let dateStr  = day.date.formatted(.dateTime.month(.wide).day()).uppercased()
        drawText("DAY \(number)  ·  \(weekday), \(dateStr)",
                 x: margin, width: pageW - margin * 2,
                 size: 10, weight: .semibold, color: .systemGray)
        y += 20

        let items = day.sortedItems
        if items.isEmpty {
            drawText("No items planned", x: contentX, width: contentW,
                     size: 11, color: .systemGray3)
            y += 18
        } else {
            for item in items { drawItem(item) }
        }

        y += 10; rule(); y += 18
    }

    // MARK: - Item

    private func drawItem(_ item: ItineraryItem) {
        // Estimate minimum height and page-break if needed
        space(40)

        let rowTop = y

        // ── Time column (always single line, monospaced) ──────────────────
        let timeStr = item.time.map { $0.formatted(.dateTime.hour().minute()) } ?? "–"
        let timeAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.monospacedDigitSystemFont(ofSize: 10, weight: .regular),
            .foregroundColor: UIColor.systemGray
        ]
        timeStr.draw(at: CGPoint(x: margin, y: rowTop + 2), withAttributes: timeAttrs)

        // ── Title (wraps if very long) ─────────────────────────────────────
        let titleText = "\(item.type.emoji)  \(item.title.isEmpty ? item.type.label : item.title)"
        let titleH = textHeight(titleText, width: contentW, size: 12, weight: .medium)
        drawText(titleText, x: contentX, width: contentW, size: 12, weight: .medium, color: .label)
        y += titleH + 4

        // ── Detail lines ──────────────────────────────────────────────────
        for line in detailLines(for: item) {
            guard !line.isEmpty else { continue }
            // Check if this line is long content (journal/note body)
            let isBody = line.count > 80
            let maxLines = isBody ? 4 : 0          // cap body text at 4 lines in PDF
            let lineH = textHeight(line, width: contentW, size: 10,
                                   maxLines: isBody ? 4 : 999)
            space(lineH + 2)
            drawText(line, x: contentX, width: contentW, size: 10, color: .systemGray,
                     maxLines: maxLines)
            y += lineH + 3
        }

        y += 6   // gap after item
    }

    // MARK: - Detail line builder

    private func detailLines(for item: ItineraryItem) -> [String] {
        var lines: [String] = []

        switch item.type {
        case .flight:
            let route = [item.details["origin"], "→",
                         item.details["destination"],
                         item.details["airline"],
                         item.details["flightNumber"]]
                .compactMap { $0 }.filter { !$0.isEmpty }
            if !route.isEmpty { lines.append(route.joined(separator: " ")) }
            var seat: [String] = []
            if let s = item.details["seat"],     !s.isEmpty { seat.append("Seat \(s)") }
            if let t = item.details["terminal"], !t.isEmpty { seat.append("Terminal \(t)") }
            if !seat.isEmpty { lines.append(seat.joined(separator: " · ")) }

        case .hotel:
            if options.includeAddresses,
               let a = item.details["address"], !a.isEmpty { lines.append(a) }
            // Parse ISO checkOut date for display
            if let coStr = item.details["checkOut"],
               let coDate = ISO8601DateFormatter().date(from: coStr) {
                let fmt = DateFormatter(); fmt.dateStyle = .medium; fmt.timeStyle = .none
                lines.append("Check-out: \(fmt.string(from: coDate))")
            }

        case .car:
            if let c = item.details["company"], !c.isEmpty { lines.append(c) }
            if options.includeAddresses {
                if let p = item.details["pickupLocation"],  !p.isEmpty { lines.append("Pickup: \(p)") }
                if let d = item.details["dropoffLocation"], !d.isEmpty { lines.append("Drop-off: \(d)") }
            }

        case .restaurant:
            if let sz = item.details["partySize"], !sz.isEmpty { lines.append("\(sz) guests") }
            if options.includeAddresses,
               let a = item.details["address"], !a.isEmpty { lines.append(a) }

        case .activity:
            if let loc = item.details["location"], !loc.isEmpty { lines.append(loc) }
            if let dur = item.details["duration"], !dur.isEmpty { lines.append(dur) }

        case .transport:
            let tt = item.details["transportType"] ?? ""
            let f  = item.details["from"] ?? ""
            let t  = item.details["to"]   ?? ""
            var p: [String] = []
            if !tt.isEmpty { p.append(tt) }
            if !f.isEmpty || !t.isEmpty { p.append("\(f) → \(t)") }
            if !p.isEmpty { lines.append(p.joined(separator: " · ")) }

        case .cruise:
            if let cl = item.details["cruiseLine"], !cl.isEmpty { lines.append(cl) }
            if let s  = item.details["shipName"],   !s.isEmpty  { lines.append(s) }
            if let p  = item.details["port"],        !p.isEmpty  { lines.append(p) }
            if let c  = item.details["cabin"],       !c.isEmpty  { lines.append("Cabin: \(c)") }

        case .note:
            if let content = item.details["content"], !content.isEmpty { lines.append(content) }

        case .journal:
            if item.details["photoFilename"] != nil { lines.append("📷 Photo attached") }
            if let content = item.details["content"], !content.isEmpty { lines.append(content) }

        case .place:
            if options.includeAddresses,
               let a = item.details["address"], !a.isEmpty { lines.append(a) }
        }

        if options.includeConfirmations,
           let conf = item.confirmationNumber, !conf.isEmpty {
            lines.append("Conf: \(conf)")
        }
        if let notes = item.notes, !notes.isEmpty { lines.append(notes) }

        return lines
    }

    // MARK: - Emergency contacts

    private func drawContacts(_ contacts: [EmergencyContact]) {
        space(60)
        drawText("EMERGENCY CONTACTS", x: margin, width: pageW - margin * 2,
                 size: 10, weight: .semibold, color: .systemGray)
        y += 20
        for contact in contacts {
            space(36)
            drawText("\(contact.name) · \(contact.relationship)",
                     x: margin, width: pageW - margin * 2,
                     size: 11, weight: .medium, color: .label)
            y += 16
            drawText(contact.phone, x: margin, width: pageW - margin * 2,
                     size: 10, color: .systemGray)
            y += 18
        }
    }

    // MARK: - Primitives

    /// Returns the rendered height of `text` clamped to `maxLines` (0 = unlimited).
    private func textHeight(_ text: String, width: CGFloat,
                            size: CGFloat, weight: UIFont.Weight = .regular,
                            maxLines: Int = 0) -> CGFloat {
        let font  = UIFont.systemFont(ofSize: size, weight: weight)
        let attrs: [NSAttributedString.Key: Any] = [.font: font]
        let bounds = (text as NSString).boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: attrs, context: nil
        )
        let raw = ceil(bounds.size.height)
        if maxLines > 0 {
            let cap = ceil(font.lineHeight * CGFloat(maxLines) + font.leading)
            return min(raw, cap)
        }
        return raw
    }

    /// Draws `text` wrapped inside a rect of `width` at the current `x`, `y`.
    /// `maxLines` > 0 clips the draw rect to that many lines.
    @discardableResult
    private func drawText(_ text: String,
                          x: CGFloat,
                          width: CGFloat,
                          size: CGFloat,
                          weight: UIFont.Weight = .regular,
                          color: UIColor,
                          maxLines: Int = 0) -> CGFloat {
        let font  = UIFont.systemFont(ofSize: size, weight: weight)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color
        ]
        let h = textHeight(text, width: width, size: size, weight: weight, maxLines: maxLines)
        let rect = CGRect(x: x, y: y, width: width, height: h)
        (text as NSString).draw(with: rect,
                                options: [.usesLineFragmentOrigin, .usesFontLeading, .truncatesLastVisibleLine],
                                attributes: attrs, context: nil)
        return h
    }

    private func rule() {
        guard let ctx = ctx else { return }
        ctx.cgContext.setStrokeColor(UIColor.systemGray4.cgColor)
        ctx.cgContext.setLineWidth(0.5)
        ctx.cgContext.move(to: CGPoint(x: margin, y: y))
        ctx.cgContext.addLine(to: CGPoint(x: pageW - margin, y: y))
        ctx.cgContext.strokePath()
    }
}
