import Foundation

struct ParsedBooking {
    var type: ItemType
    var title: String
    var departureTime: String  // "HH:MM" 24h, empty if none
    var departureDate: String  // "YYYY-MM-DD", empty if none
    var confirmationNumber: String
    var notes: String
    var details: [String: String]
    var uncertain: Bool

    static let unknown = ParsedBooking(
        type: .note, title: "", departureTime: "", departureDate: "",
        confirmationNumber: "", notes: "", details: [:], uncertain: true
    )
}

enum ParseError: LocalizedError {
    case noAPIKey
    case network(Error)
    case httpError(Int, String)
    case noContent
    case invalidJSON

    var errorDescription: String? {
        switch self {
        case .noAPIKey:
            return "No API key set. Add your Anthropic API key in Settings."
        case .network(let e):
            return "Network error: \(e.localizedDescription)"
        case .httpError(let code, let msg):
            let detail = msg.isEmpty ? "" : " — \(msg)"
            if code == 401 { return "Invalid API key (401). Check the key in Settings." }
            return "API error (\(code))\(detail)"
        case .noContent:
            return "No response from API."
        case .invalidJSON:
            return "Could not understand the confirmation. Try again."
        }
    }
}

struct ParseService {
    private static let anthropicEndpoint  = URL(string: "https://api.anthropic.com/v1/messages")!
    private static let netlifyEndpoint    = URL(string: "https://happenuponapp.netlify.app/.netlify/functions/parse-email")!
    private static let appSecret          = "claude262626"
    private static let proModel           = "claude-haiku-4-5-20251001"   // used by Netlify proxy
    private static let directModel        = "claude-3-5-haiku-20241022"   // broad availability for BYOK users

    /// Returns one or more parsed bookings from a confirmation email.
    /// Pro users route through the Netlify proxy; free users use their own API key.
    static func parse(text: String, isPro: Bool = false) async throws -> [ParsedBooking] {
        if isPro {
            return try await parseViaNnetlify(text: text)
        }
        return try await parseDirectly(text: text)
    }

    // MARK: - Pro path: Netlify proxy

    private static func parseViaNnetlify(text: String) async throws -> [ParsedBooking] {
        var request = URLRequest(url: netlifyEndpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(appSecret, forHTTPHeaderField: "x-happenupon-secret")
        request.httpBody = try JSONSerialization.data(withJSONObject: ["emailText": text])

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw ParseError.network(error)
        }

        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw ParseError.httpError(http.statusCode, body)
        }

        guard let rawText = String(data: data, encoding: .utf8) else {
            throw ParseError.noContent
        }

        return try decodeBookings(from: rawText)
    }

    // MARK: - Free path: direct Anthropic call

    private static func parseDirectly(text: String) async throws -> [ParsedBooking] {
        guard let apiKey = APIKeyService.shared.load(), !apiKey.isEmpty else { throw ParseError.noAPIKey }

        let systemPrompt = """
        You are a travel confirmation email parser. Extract ALL bookings from the text and return ONLY valid JSON — no markdown, no explanation, no code fences.

        MULTIPLE BOOKINGS (e.g. round-trip flights, multi-item emails): return a JSON ARRAY where each element is one booking.
        SINGLE BOOKING: return a single JSON object (NOT wrapped in an array).

        Rules:
        - Round-trip flights: create TWO separate flight objects, one per leg, each with its own correct date.
        - Multiple passengers with different seats: combine seats with " / " (e.g. "42L / 42K").
        - Airline codes: FR = Ryanair, UA = United, BA = British Airways, AA = American, EI = Aer Lingus, IB = Iberia, VY = Vueling, EZY = easyJet, W6 = Wizz Air.
        - IATA codes: EWR = Newark, JFK = New York JFK, BCN = Barcelona, PMI = Palma de Mallorca, LHR = London Heathrow, CDG = Paris Charles de Gaulle, MAD = Madrid, etc.
        - departureDate: the ACTUAL FLIGHT departure date in YYYY-MM-DD. In two-column airline layouts the LEFT date is departure, the RIGHT date is arrival. In stacked layouts (two dates on consecutive lines followed by two times) the FIRST date is departure, the SECOND is arrival. IGNORE any "Date of purchase", "Booking date", "Issue date", or "Date of transaction" fields — those are purchase metadata, never flight dates.
        - departureTime: the DEPARTURE time only (first/left time). Arrival time goes in "notes" as "Arrives HH:MM".
        - Leave fields as "" if not found. Do not guess.

        FLIGHT schema:
        {"type":"flight","title":"[Airline name]","airline":"[Airline name]","flightNumber":"[e.g. UA120]","origin":"[3-letter IATA]","destination":"[3-letter IATA]","departureDate":"[YYYY-MM-DD]","departureTime":"[HH:MM 24h or empty]","seat":"[combined seats e.g. 42L / 42K]","terminal":"[terminal or empty]","confirmationNumber":"[conf# or empty]","notes":"[e.g. Arrives 09:00]","uncertain":false}

        HOTEL schema:
        {"type":"hotel","title":"[Hotel Name]","address":"[full address or empty]","checkInDate":"[YYYY-MM-DD]","checkInTime":"[HH:MM 24h or empty]","checkOutDate":"[YYYY-MM-DD]","checkOutTime":"[HH:MM 24h or empty]","nights":"[number or empty]","guests":"[number or empty]","confirmationNumber":"[conf# or empty]","notes":"","uncertain":false}
        For hotels: departureDate = checkInDate, departureTime = checkInTime (used for calendar matching).

        CAR RENTAL schema:
        {"type":"car","title":"[Company]","company":"[Company]","pickupLocation":"[location or empty]","dropoffLocation":"[location or empty]","confirmationNumber":"[conf# or empty]","notes":"","uncertain":false}

        RESTAURANT schema:
        {"type":"restaurant","title":"[Name]","address":"[address or empty]","partySize":"[number or empty]","confirmationNumber":"[conf# or empty]","notes":"","uncertain":false}

        ACTIVITY schema:
        {"type":"activity","title":"[Name]","location":"[address or empty]","duration":"[e.g. 2 hours or empty]","confirmationNumber":"[conf# or empty]","notes":"","uncertain":false}

        If the type is unclear, use "note" type and set "uncertain":true.
        """

        let requestBody: [String: Any] = [
            "model": directModel,
            "max_tokens": 1024,
            "system": systemPrompt,
            "messages": [["role": "user", "content": "Parse this travel confirmation:\n\n\(text)"]]
        ]

        var request = URLRequest(url: anthropicEndpoint)
        request.httpMethod = "POST"
        request.setValue(apiKey.trimmingCharacters(in: .whitespacesAndNewlines),
                         forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw ParseError.network(error)
        }

        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            // Surface the API error message so the user knows what went wrong
            let body = String(data: data, encoding: .utf8) ?? ""
            let apiMsg = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])
                .flatMap { $0["error"] as? [String: Any] }
                .flatMap { $0["message"] as? String }
            throw ParseError.httpError(http.statusCode, apiMsg ?? body)
        }

        guard let envelope = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let contentArray = envelope["content"] as? [[String: Any]],
              let rawText = contentArray.first?["text"] as? String else {
            throw ParseError.noContent
        }

        return try decodeBookings(from: rawText)
    }

    // MARK: - Shared decode

    private static func decodeBookings(from rawText: String) throws -> [ParsedBooking] {
        let cleaned = rawText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard let jsonData = cleaned.data(using: .utf8) else { throw ParseError.invalidJSON }

        var bookings: [ParsedBooking]
        if let array = try? JSONSerialization.jsonObject(with: jsonData) as? [[String: Any]] {
            bookings = array.map { booking(from: $0) }
            if bookings.isEmpty { return [.unknown] }
        } else if let single = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] {
            bookings = [booking(from: single)]
        } else {
            throw ParseError.invalidJSON
        }

        return bookings.flatMap { expandHotel($0) }
    }

    /// Splits a hotel ParsedBooking into [checkIn, checkOut] when both dates are present.
    private static func expandHotel(_ b: ParsedBooking) -> [ParsedBooking] {
        guard b.type == .hotel,
              let cinDate  = b.details["checkInDate"],  !cinDate.isEmpty,
              let coutDate = b.details["checkOutDate"], !coutDate.isEmpty
        else { return [b] }

        let cinTime  = b.details["checkInTime"]  ?? ""
        let coutTime = b.details["checkOutTime"] ?? ""

        var checkIn = b
        checkIn.title         = b.title
        checkIn.departureDate = cinDate
        checkIn.departureTime = cinTime
        checkIn.notes         = cinTime.isEmpty ? "Check-in" : "Check-in \(cinTime)"

        var checkOut = b
        checkOut.title         = b.title
        checkOut.departureDate = coutDate
        checkOut.departureTime = coutTime
        checkOut.notes         = coutTime.isEmpty ? "Check-out" : "Check-out \(coutTime)"
        // Store a flag so the row/form can label it correctly
        checkOut.details["eventRole"] = "checkout"

        return [checkIn, checkOut]
    }

    private static func booking(from dict: [String: Any]) -> ParsedBooking {
        let typeStr   = dict["type"] as? String ?? "note"
        let type      = ItemType(rawValue: typeStr) ?? .note
        let title     = dict["title"] as? String ?? ""
        let conf      = dict["confirmationNumber"] as? String ?? ""
        let notes     = dict["notes"] as? String ?? ""
        let uncertain = dict["uncertain"] as? Bool ?? false
        let dept      = dict["departureTime"] as? String ?? ""
        let deptDate  = dict["departureDate"] as? String ?? ""

        var details: [String: String] = [:]
        switch type {
        case .flight:
            details["airline"]      = dict["airline"] as? String ?? ""
            details["flightNumber"] = dict["flightNumber"] as? String ?? ""
            details["origin"]       = dict["origin"] as? String ?? ""
            details["destination"]  = dict["destination"] as? String ?? ""
            details["seat"]         = dict["seat"] as? String ?? ""
            details["terminal"]     = dict["terminal"] as? String ?? ""
        case .hotel:
            details["address"]      = dict["address"] as? String ?? ""
            details["checkInDate"]  = dict["checkInDate"] as? String ?? ""
            details["checkInTime"]  = dict["checkInTime"] as? String ?? ""
            details["checkOutDate"] = dict["checkOutDate"] as? String ?? ""
            details["checkOutTime"] = dict["checkOutTime"] as? String ?? ""
            details["nights"]       = dict["nights"] as? String ?? ""
            details["guests"]       = dict["guests"] as? String ?? ""
        case .car:
            details["company"]         = dict["company"] as? String ?? ""
            details["pickupLocation"]  = dict["pickupLocation"] as? String ?? ""
            details["dropoffLocation"] = dict["dropoffLocation"] as? String ?? ""
        case .restaurant:
            details["address"]   = dict["address"] as? String ?? ""
            details["partySize"] = dict["partySize"] as? String ?? ""
        case .activity:
            details["location"] = dict["location"] as? String ?? ""
            details["duration"] = dict["duration"] as? String ?? ""
        default: break
        }

        // For hotels, use check-in date/time as the calendar anchor
        let resolvedDate = (type == .hotel && deptDate.isEmpty) ? (details["checkInDate"] ?? "") : deptDate
        let resolvedTime = (type == .hotel && dept.isEmpty)     ? (details["checkInTime"] ?? "") : dept

        return ParsedBooking(type: type, title: title, departureTime: resolvedTime,
                             departureDate: resolvedDate, confirmationNumber: conf,
                             notes: notes, details: details, uncertain: uncertain)
    }
}
