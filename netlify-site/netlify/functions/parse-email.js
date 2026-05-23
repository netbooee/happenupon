exports.handler = async function (event) {
  // Only allow POST
  if (event.httpMethod !== "POST") {
    return { statusCode: 405, body: "Method Not Allowed" };
  }

  // Verify app secret
  const secret = event.headers["x-happenupon-secret"];
  if (secret !== process.env.APP_SECRET) {
    return { statusCode: 401, body: "Unauthorized" };
  }

  let emailText;
  try {
    const body = JSON.parse(event.body);
    emailText = body.emailText;
    if (!emailText) throw new Error("Missing emailText");
  } catch {
    return { statusCode: 400, body: "Bad Request" };
  }

  const apiKey = process.env.ANTHROPIC_API_KEY;
  if (!apiKey) {
    return { statusCode: 500, body: "Server configuration error: missing API key" };
  }

  const systemPrompt = `You are a travel confirmation email parser. Extract ALL bookings from the text and return ONLY valid JSON — no markdown, no explanation, no code fences.

MULTIPLE BOOKINGS (e.g. round-trip flights, multi-item emails): return a JSON ARRAY where each element is one booking.
SINGLE BOOKING: return a single JSON object (NOT wrapped in an array).

Rules:
- Round-trip flights: create TWO separate flight objects, one per leg, each with its own correct date.
- Multiple passengers with different seats: combine seats with " / " (e.g. "42L / 42K").
- Airline codes: FR = Ryanair, UA = United, BA = British Airways, AA = American, EI = Aer Lingus, IB = Iberia, VY = Vueling, EZY = easyJet, W6 = Wizz Air.
- IATA codes: EWR = Newark, JFK = New York JFK, BCN = Barcelona, PMI = Palma de Mallorca, LHR = London Heathrow, CDG = Paris Charles de Gaulle, MAD = Madrid, etc.
- departureDate: the ACTUAL FLIGHT departure date in YYYY-MM-DD. In two-column airline layouts the LEFT date is departure, the RIGHT date is arrival. IGNORE any "Date of purchase", "Booking date", or "Issue date" fields.
- departureTime: the DEPARTURE time only (left column). Arrival time goes in "notes" as "Arrives HH:MM".
- Leave fields as "" if not found. Do not guess.

FLIGHT schema:
{"type":"flight","title":"[Airline name]","airline":"[Airline name]","flightNumber":"[e.g. UA120]","origin":"[3-letter IATA]","destination":"[3-letter IATA]","departureDate":"[YYYY-MM-DD]","departureTime":"[HH:MM 24h or empty]","seat":"[combined seats]","terminal":"[terminal or empty]","confirmationNumber":"[conf# or empty]","notes":"[e.g. Arrives 09:00]","uncertain":false}

HOTEL schema:
{"type":"hotel","title":"[Hotel Name]","address":"[full address or empty]","checkInDate":"[YYYY-MM-DD]","checkInTime":"[HH:MM 24h or empty]","checkOutDate":"[YYYY-MM-DD]","checkOutTime":"[HH:MM 24h or empty]","nights":"[number or empty]","guests":"[number or empty]","confirmationNumber":"[conf# or empty]","notes":"","uncertain":false}

CAR RENTAL schema:
{"type":"car","title":"[Company]","company":"[Company]","pickupLocation":"[location or empty]","dropoffLocation":"[location or empty]","confirmationNumber":"[conf# or empty]","notes":"","uncertain":false}

RESTAURANT schema:
{"type":"restaurant","title":"[Name]","address":"[address or empty]","partySize":"[number or empty]","confirmationNumber":"[conf# or empty]","notes":"","uncertain":false}

ACTIVITY schema:
{"type":"activity","title":"[Name]","location":"[address or empty]","duration":"[e.g. 2 hours or empty]","confirmationNumber":"[conf# or empty]","notes":"","uncertain":false}

If the type is unclear, use "note" type and set "uncertain":true.`;

  try {
    const response = await fetch("https://api.anthropic.com/v1/messages", {
      method: "POST",
      headers: {
        "x-api-key": apiKey,
        "anthropic-version": "2023-06-01",
        "content-type": "application/json",
      },
      body: JSON.stringify({
        model: "claude-haiku-4-5-20251001",
        max_tokens: 1024,
        system: systemPrompt,
        messages: [
          {
            role: "user",
            content: `Parse this travel confirmation:\n\n${emailText}`,
          },
        ],
      }),
    });

    if (!response.ok) {
      const errText = await response.text();
      console.error("Anthropic error:", response.status, errText);
      return {
        statusCode: 502,
        body: `Anthropic API error: ${response.status}`,
      };
    }

    const data = await response.json();
    const text = data.content?.[0]?.text ?? "";

    return {
      statusCode: 200,
      headers: { "Content-Type": "text/plain" },
      body: text,
    };
  } catch (err) {
    console.error("Function error:", err);
    return { statusCode: 502, body: `Function error: ${err.message}` };
  }
};
