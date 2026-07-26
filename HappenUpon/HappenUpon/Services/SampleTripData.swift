import Foundation
import SwiftData
import UIKit

// MARK: - Sample showcase trip (Japan, 10 days)
// Inserted once on first launch. Marked isSample = true so it never
// counts against the free-tier 3-trip limit.

enum SampleTripData {

    static func insert(into context: ModelContext) {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard
            let data   = json.data(using: .utf8),
            let export = try? decoder.decode(TripExport.self, from: data)
        else { return }

        // Shift all dates so the trip always starts ~45 days from today,
        // keeping it in "Upcoming" for every new install regardless of when
        // the app is downloaded.
        let cal         = Calendar.current
        let today       = cal.startOfDay(for: Date())
        let targetStart = cal.date(byAdding: .day, value: 45, to: today) ?? export.startDate
        let jsonStart   = cal.startOfDay(for: export.startDate)
        let deltaDays   = cal.dateComponents([.day], from: jsonStart, to: targetStart).day ?? 0

        func shifted(_ date: Date) -> Date {
            cal.date(byAdding: .day, value: deltaDays, to: date) ?? date
        }

        let trip = Trip(
            name:        export.name,
            destination: export.destination,
            emoji:       export.emoji,
            startDate:   shifted(export.startDate),
            endDate:     shifted(export.endDate)
        )
        trip.isSample = true

        // Seed the bundled hero photo once at insertion time.
        // HeroPhotoService copies it to Documents/TripHeroes/<UUID>.jpg —
        // the same path used by all other trip hero photos.
        if let heroImg = UIImage(named: "SampleJapanHero"),
           let filename = HeroPhotoService.save(heroImg, for: trip.id) {
            trip.heroPhotoURL = filename
        }

        context.insert(trip)

        for dayExport in export.days {
            let day = TripDay(date: shifted(dayExport.date))
            day.trip = trip
            trip.days = (trip.days ?? []) + [day]
            context.insert(day)

            for itemExport in dayExport.items {
                let item = ItineraryItem(
                    type:  ItemType(rawValue: itemExport.type) ?? .note,
                    title: itemExport.title,
                    time:  itemExport.time.map { shifted($0) }
                )
                item.confirmationNumber = itemExport.confirmationNumber
                item.notes              = itemExport.notes
                item.details            = itemExport.details
                item.day                = day
                day.items = (day.items ?? []) + [item]
                context.insert(item)
            }
        }

        try? context.save()
    }

    // MARK: - JSON payload

    private static let json = #"""
    {
      "id": "f47ac10b-58cc-4372-a567-0e02b2c3d479",
      "name": "Japan Summer Adventure",
      "destination": "Tokyo, Kyoto & Osaka, Japan",
      "emoji": "🗾",
      "startDate": "2026-07-01T00:00:00Z",
      "endDate": "2026-07-10T00:00:00Z",
      "days": [
        {
          "date": "2026-07-01T00:00:00Z",
          "items": [
            {
              "type": "note",
              "title": "Pre-Flight Checklist",
              "time": null,
              "confirmationNumber": null,
              "notes": null,
              "details": {
                "content": "✅ Passports & visas confirmed\n✅ JR Pass printed and ready (activate at airport)\n✅ Yen exchanged — carry ¥50,000 cash (many places don't take cards)\n✅ Pocket WiFi reserved — pick up at NRT arrivals\n✅ Download Google Translate Japanese offline pack\n✅ Notify bank of travel dates\n✅ Pack umbrella — rainy season overlap possible\n⚠️ Weight limit: 23kg checked + 10kg carry-on"
              }
            },
            {
              "type": "flight",
              "title": "LAX → Tokyo Narita (NRT)",
              "time": "2026-07-01T18:00:00Z",
              "confirmationNumber": "JAL7742X",
              "notes": "Check in at least 3 hours early. Terminal B international departures. Lounge access with Priority Pass — Qantas International Lounge, Level 4.",
              "details": {
                "airline": "Japan Airlines",
                "flightNumber": "JL062",
                "origin": "LAX",
                "destination": "NRT",
                "seat": "12A",
                "terminal": "B",
                "cabin": "Economy",
                "duration": "11h 45m"
              }
            },
            {
              "type": "note",
              "title": "Flight Tips",
              "time": null,
              "confirmationNumber": null,
              "notes": null,
              "details": {
                "content": "Flight is 11h 45min. Meal service ~1hr after departure and 2hrs before landing. Set watch to JST (+9) when boarding. Stay hydrated — airplane air is very dry. Sleep mask and neck pillow in carry-on."
              }
            }
          ]
        },
        {
          "date": "2026-07-02T00:00:00Z",
          "items": [
            {
              "type": "transport",
              "title": "Narita Express to Shinjuku",
              "time": "2026-07-02T01:30:00Z",
              "confirmationNumber": null,
              "notes": "Use JR Pass — no extra charge. Platform 1 in the basement of the arrivals terminal. Takes ~90 minutes. Luggage goes in overhead racks.",
              "details": {
                "transportType": "Train",
                "from": "Narita Airport Terminal 1",
                "to": "Shinjuku Station"
              }
            },
            {
              "type": "hotel",
              "title": "Park Hyatt Tokyo",
              "time": "2026-07-02T06:00:00Z",
              "confirmationNumber": "PHT-88321",
              "notes": "Floors 39–52 of Shinjuku Park Tower. Early check-in requested. Ask for a room facing Mt. Fuji (west side). Pool on 47F is heated year-round. New York Bar on 52F — worth the cover charge for the view.",
              "details": {
                "address": "3-7-1-2 Nishi-Shinjuku, Shinjuku-ku, Tokyo 163-1055, Japan",
                "checkOut": "2026-07-06T01:00:00Z"
              }
            },
            {
              "type": "place",
              "title": "Shinjuku Gyoen National Garden",
              "time": "2026-07-02T23:00:00Z",
              "confirmationNumber": null,
              "notes": "One of Tokyo's largest parks — perfect antidote to jet lag. French, English, and Japanese garden sections. ¥500 entry. No alcohol allowed inside.",
              "details": {
                "address": "11 Naitomachi, Shinjuku City, Tokyo 160-0014, Japan"
              }
            },
            {
              "type": "restaurant",
              "title": "Dinner at Sushi Yoshitake",
              "time": "2026-07-02T09:00:00Z",
              "confirmationNumber": "YOSHITAKE-R2",
              "notes": "3 Michelin stars. Omakase only — ¥33,000 per person. 8 seats at the counter. No strong perfumes. Pairs beautifully with the sake flight (+¥8,000).",
              "details": {
                "address": "6F, 9-7-4 Ginza, Chuo-ku, Tokyo 104-0061, Japan",
                "partySize": "2"
              }
            },
            {
              "type": "journal",
              "title": "Arrival in Tokyo",
              "time": null,
              "confirmationNumber": null,
              "notes": null,
              "details": {
                "content": "The moment the plane banked over Tokyo Bay and I saw the city sprawl in every direction — millions of lights stitched together like a circuit board — I understood why people fall in love with this place before they even land. Narita was immaculate. The Narita Express was punctual to the second. And Shinjuku at dusk is something else entirely: neon and cigarette smoke and the smell of yakitori drifting from a dozen alley restaurants. Jet lag is going to destroy me tonight, but I don't care."
              }
            }
          ]
        },
        {
          "date": "2026-07-03T00:00:00Z",
          "items": [
            {
              "type": "restaurant",
              "title": "Breakfast — Tsukiji Outer Market",
              "time": "2026-07-03T22:00:00Z",
              "confirmationNumber": null,
              "notes": "The outer market is still the best breakfast in the city. Tamagoyaki from Yamachō is unmissable. Fresh uni on rice at Sushi Daiwa — arrive by 6am or expect a 2hr line.",
              "details": {
                "address": "4-16-2 Tsukiji, Chuo City, Tokyo 104-0045, Japan",
                "partySize": "2"
              }
            },
            {
              "type": "transport",
              "title": "Tokyo Metro — Hibiya Line",
              "time": "2026-07-03T23:30:00Z",
              "confirmationNumber": null,
              "notes": "Buy a Suica card at any station — load ¥5,000 to start. Works on all metro lines and most convenience stores.",
              "details": {
                "transportType": "Metro",
                "from": "Tsukiji Station",
                "to": "Asakusa Station"
              }
            },
            {
              "type": "place",
              "title": "Senso-ji Temple",
              "time": "2026-07-04T00:00:00Z",
              "confirmationNumber": null,
              "notes": "Tokyo's oldest temple, founded 628 AD. Arrive before 8am to beat tour groups. Draw an omikuji fortune for ¥100. Tie bad fortunes to the rack to leave them behind.",
              "details": {
                "address": "2-3-1 Asakusa, Taito City, Tokyo 111-0032, Japan"
              }
            },
            {
              "type": "activity",
              "title": "teamLab Planets",
              "time": "2026-07-04T05:00:00Z",
              "confirmationNumber": "TLP-20260703-441",
              "notes": "Pre-booked 2pm slot. Walk barefoot through water installations. Wear shorts or roll up pants. No large bags — lockers provided. Allow 90 minutes minimum.",
              "details": {
                "location": "6-1-16 Toyosu, Koto City, Tokyo 135-0061, Japan",
                "duration": "90 minutes"
              }
            },
            {
              "type": "restaurant",
              "title": "Ichiran Ramen — Shibuya",
              "time": "2026-07-04T09:00:00Z",
              "confirmationNumber": null,
              "notes": "Solo dining booths for maximum ramen concentration. Fill the flavor form: richness 5/5, garlic 1 clove, green onion yes, extra noodles +¥120. Open 24 hours.",
              "details": {
                "address": "1-22-7 Jinnan, Shibuya City, Tokyo 150-0041, Japan",
                "partySize": "2"
              }
            },
            {
              "type": "note",
              "title": "Shibuya Crossing Tips",
              "time": null,
              "confirmationNumber": null,
              "notes": null,
              "details": {
                "content": "After ramen, walk 5 minutes to Shibuya Crossing — the busiest pedestrian intersection on Earth. Best view is from the 2F Starbucks (grab window seats early) or Mag's Park rooftop. The scramble happens every ~2 minutes."
              }
            }
          ]
        },
        {
          "date": "2026-07-04T00:00:00Z",
          "items": [
            {
              "type": "car",
              "title": "Toyota Alphard — Nippon Rent-A-Car",
              "time": "2026-07-04T23:00:00Z",
              "confirmationNumber": "NRC-4429201",
              "notes": "International Driving Permit required — pick up at Shinjuku Station South Exit. Navigation in English. ETC card included for expressways. Drop off at Osaka Umeda branch Jul 10.",
              "details": {
                "company": "Nippon Rent-A-Car",
                "pickupLocation": "Shinjuku Station South, Tokyo",
                "dropoffLocation": "Osaka Umeda Branch"
              }
            },
            {
              "type": "place",
              "title": "Meiji Shrine",
              "time": "2026-07-05T00:00:00Z",
              "confirmationNumber": null,
              "notes": "Dedicated to Emperor Meiji and Empress Shoken. The forested walk to the shrine is deeply peaceful. Leave a wish on an ema wooden plaque (¥500). Free entry.",
              "details": {
                "address": "1-1 Yoyogikamizonocho, Shibuya City, Tokyo 151-8557, Japan"
              }
            },
            {
              "type": "activity",
              "title": "Akihabara Electronics & Anime District",
              "time": "2026-07-05T02:00:00Z",
              "confirmationNumber": null,
              "notes": "Multi-story stores for electronics, anime, manga, and retro games. Don't miss: Yodobashi Camera (8 floors), Super Potato (retro games), Radio Kaikan.",
              "details": {
                "location": "Akihabara, Chiyoda City, Tokyo",
                "duration": "3 hours"
              }
            },
            {
              "type": "restaurant",
              "title": "Tempura Kondo",
              "time": "2026-07-05T05:00:00Z",
              "confirmationNumber": "KONDO-0704",
              "notes": "2 Michelin stars. Chef Fumio Kondo is legendary — his carrot tempura is life-changing. Lunch course ¥15,000. Counter seating preferred.",
              "details": {
                "address": "9F, 5-5-13 Ginza, Chuo City, Tokyo 104-0061, Japan",
                "partySize": "2"
              }
            },
            {
              "type": "note",
              "title": "Currency & Cash Tips",
              "time": null,
              "confirmationNumber": null,
              "notes": null,
              "details": {
                "content": "Best ATMs: 7-Eleven and Japan Post — accept foreign cards with no fee. Avoid hotel ATMs (bad rates). Keep small bills — ¥1,000 notes essential for vending machines. Many traditional restaurants and temple entry fees are cash only."
              }
            }
          ]
        },
        {
          "date": "2026-07-05T00:00:00Z",
          "items": [
            {
              "type": "transport",
              "title": "Tobu Railway to Nikkō (day trip)",
              "time": "2026-07-05T22:00:00Z",
              "confirmationNumber": null,
              "notes": "Tobu Special Express from Asakusa — JR Pass not valid. ¥2,720 one-way, 2 hours. Buy Tobu Nikkō All Area Pass for buses once there.",
              "details": {
                "transportType": "Train",
                "from": "Asakusa Station, Tokyo",
                "to": "Nikkō Station"
              }
            },
            {
              "type": "activity",
              "title": "Tōshō-gū Shrine Complex",
              "time": "2026-07-06T00:00:00Z",
              "confirmationNumber": null,
              "notes": "UNESCO World Heritage Site. Burial place of Tokugawa Ieyasu. Entry ¥1,300. The Yōmeimon Gate has 508 carved decorations. Find the three wise monkeys on the Sacred Stable. Allow 3 hours.",
              "details": {
                "location": "2301 Sannai, Nikko, Tochigi 321-1431, Japan",
                "duration": "3 hours"
              }
            },
            {
              "type": "place",
              "title": "Kegon Falls",
              "time": "2026-07-06T03:00:00Z",
              "confirmationNumber": null,
              "notes": "97-meter waterfall — one of Japan's three most beautiful. Take the elevator down (¥570) for the mist-soaked lower deck. Best in late afternoon light.",
              "details": {
                "address": "Chugushi, Nikko, Tochigi 321-1661, Japan"
              }
            },
            {
              "type": "restaurant",
              "title": "Lunch at Meiji no Yakata",
              "time": "2026-07-06T02:00:00Z",
              "confirmationNumber": null,
              "notes": "Western-style restaurant in a beautiful 1873 stone building. Famous for Nikkō yuba cream stew. Outside terrace overlooks the cedar forest. Arrive before 11:30am.",
              "details": {
                "address": "2339-1 Sannai, Nikko, Tochigi 321-1431, Japan",
                "partySize": "2"
              }
            },
            {
              "type": "journal",
              "title": "Nikkō Day Trip",
              "time": null,
              "confirmationNumber": null,
              "notes": null,
              "details": {
                "content": "The cedar-lined avenue approaching Tōshō-gū is one of those rare moments where you feel genuinely small in the best possible way — trees planted in 1626, still standing, still filtering the mountain light into pale green columns. The shrine complex is maximalist in the best Edo-period way: gold leaf and lacquer and dragons everywhere, yet it doesn't feel gaudy. It feels like a declaration. Kegon Falls in the afternoon mist was almost too beautiful to photograph."
              }
            }
          ]
        },
        {
          "date": "2026-07-06T00:00:00Z",
          "items": [
            {
              "type": "transport",
              "title": "Shinkansen Nozomi — Tokyo to Kyoto",
              "time": "2026-07-06T23:00:00Z",
              "confirmationNumber": "JR-NOZOMI-881",
              "notes": "Fastest option (2h 15min) — NOT covered by JR Pass. Ticket ¥13,850 per person. Seats 11A/11B — right side for Mt. Fuji views ~45min in. Buy ekiben (station bento) at Tokyo Station before boarding.",
              "details": {
                "transportType": "Train",
                "from": "Tokyo Station",
                "to": "Kyoto Station"
              }
            },
            {
              "type": "hotel",
              "title": "The Ritz-Carlton Kyoto",
              "time": "2026-07-07T03:00:00Z",
              "confirmationNumber": "RC-KYT-11093",
              "notes": "On the banks of the Kamogawa River. Ask for a river-facing room. Free bicycles for guests — the best way to see Kyoto. Breakfast included: Japanese set with Kyoto-style pickles is exceptional.",
              "details": {
                "address": "Kamogawa Nijo-Ohashi Hotori, Nakagyo Ward, Kyoto 604-0902, Japan",
                "checkOut": "2026-07-08T02:00:00Z"
              }
            },
            {
              "type": "place",
              "title": "Nishiki Market",
              "time": "2026-07-07T06:00:00Z",
              "confirmationNumber": null,
              "notes": "Called 'Kyoto's Kitchen' — a 400-year-old covered market 5 blocks long. Try: pickled vegetables (tsukemono), fresh yuba, tamagoyaki on a stick, matcha soft serve. Very narrow on weekends — go early.",
              "details": {
                "address": "Nishiki Market, Nakagyo Ward, Kyoto 604-8054, Japan"
              }
            },
            {
              "type": "restaurant",
              "title": "Kaiseki Dinner — Kikunoi Honten",
              "time": "2026-07-07T09:00:00Z",
              "confirmationNumber": "KIKUNOI-0706",
              "notes": "3 Michelin stars. Seasonal kaiseki — 12 courses of Kyoto cuisine. ¥25,000 per person. Request the private tatami room. Dress code: smart casual, no shorts.",
              "details": {
                "address": "459 Shimokawara-cho, Higashiyama Ward, Kyoto 605-0825, Japan",
                "partySize": "2"
              }
            }
          ]
        },
        {
          "date": "2026-07-07T00:00:00Z",
          "items": [
            {
              "type": "activity",
              "title": "Arashiyama Bamboo Grove & Tenryu-ji",
              "time": "2026-07-07T22:30:00Z",
              "confirmationNumber": null,
              "notes": "Go at 6am before tour groups arrive. Tenryu-ji garden (¥500) is a UNESCO site with a 14th-century pond garden. Rent a boat on the Ōi River after (¥1,500/30min).",
              "details": {
                "location": "Sagaogurayama Tabuchiyamacho, Ukyo Ward, Kyoto 616-0005, Japan",
                "duration": "3 hours"
              }
            },
            {
              "type": "place",
              "title": "Fushimi Inari-taisha Shrine",
              "time": "2026-07-07T04:00:00Z",
              "confirmationNumber": null,
              "notes": "10,000 vermillion torii gates winding up Mt. Inari. Free, open 24 hours. Full hike takes 2–3 hours — upper paths are far less crowded. Foxes (kitsune) are sacred messengers here.",
              "details": {
                "address": "68 Fukakusa Yabunouchicho, Fushimi Ward, Kyoto 612-0882, Japan"
              }
            },
            {
              "type": "activity",
              "title": "Traditional Tea Ceremony — En",
              "time": "2026-07-08T01:00:00Z",
              "confirmationNumber": "EN-CEREMONY-443",
              "notes": "60-minute ceremony in a 200-year-old machiya townhouse. Kimono dressing included. Learn the four principles: harmony, respect, purity, tranquility.",
              "details": {
                "location": "Gion, Higashiyama Ward, Kyoto",
                "duration": "60 minutes"
              }
            },
            {
              "type": "restaurant",
              "title": "Tofu Cuisine — Tousuiro",
              "time": "2026-07-08T07:30:00Z",
              "confirmationNumber": "TOUSUIRO-R1",
              "notes": "Kyoto-style yudofu (tofu hot pot) overlooking a private garden. Set menu includes 11 tofu dishes — creamy, silky. ¥6,000 lunch course. Remove shoes at entrance.",
              "details": {
                "address": "408-1 Nanzenji Fukuchicho, Sakyo Ward, Kyoto 606-8435, Japan",
                "partySize": "2"
              }
            },
            {
              "type": "note",
              "title": "Kyoto Walking Tips",
              "time": null,
              "confirmationNumber": null,
              "notes": null,
              "details": {
                "content": "🚲 Use hotel bikes for Nishiki → Gion → Heian Shrine loop (~5km, flat)\n🚌 Bus Day Pass ¥700 — covers most sights\n⚠️ Gion at night: no flash photography near Hanamikoji, speak quietly\n📍 Kinkaku-ji (Golden Pavilion): go at opening (9am) to avoid crowds\n🌸 Philosopher's Path: 2km canal walk — beautiful even without blossoms"
              }
            },
            {
              "type": "journal",
              "title": "Kyoto Reflections",
              "time": null,
              "confirmationNumber": null,
              "notes": null,
              "details": {
                "content": "Kyoto teaches patience. You have to be willing to get up before the city does, to arrive at the bamboo grove in near-darkness, to find a torii gate with no one else in the frame. At Fushimi Inari at 6am, with mist threading through the orange gates and crows making their strange complaints from the cedar canopy — that was as close to transcendent as a tourist can reasonably expect. The tea ceremony in the evening was meditative in a way I didn't anticipate. An hour of slowing all the way down."
              }
            }
          ]
        },
        {
          "date": "2026-07-08T00:00:00Z",
          "items": [
            {
              "type": "transport",
              "title": "Shinkansen Hikari — Kyoto to Osaka",
              "time": "2026-07-08T22:00:00Z",
              "confirmationNumber": null,
              "notes": "15 minutes — shortest Shinkansen leg possible. JR Pass valid. Luggage forwarding (takkyubin) from Ritz to Conrad: ¥1,500, arrives same afternoon.",
              "details": {
                "transportType": "Train",
                "from": "Kyoto Station",
                "to": "Osaka Station (Shin-Osaka)"
              }
            },
            {
              "type": "hotel",
              "title": "Conrad Osaka",
              "time": "2026-07-09T03:00:00Z",
              "confirmationNumber": "CON-OSK-77431",
              "notes": "Floors 33–40 of Nakanoshima Festival Tower West. Infinity pool on 40F with Osaka skyline views. Request 'Dojima River view' corner room. Sky Bar opens at 5pm — best sunset in Osaka.",
              "details": {
                "address": "3-2-4 Nakanoshima, Kita Ward, Osaka 530-0005, Japan",
                "checkOut": "2026-07-10T02:00:00Z"
              }
            },
            {
              "type": "activity",
              "title": "Osaka Castle & Museum",
              "time": "2026-07-09T01:00:00Z",
              "confirmationNumber": null,
              "notes": "Originally built 1583 by Toyotomi Hideyoshi. 8-floor museum inside — ¥600 entry. 8th floor observation deck for panoramic views. Nishino-maru Garden (¥350) has the best photo angle.",
              "details": {
                "location": "1-1 Osakajo, Chuo Ward, Osaka 540-0002, Japan",
                "duration": "2 hours"
              }
            },
            {
              "type": "restaurant",
              "title": "Okonomiyaki — Mizuno",
              "time": "2026-07-09T07:00:00Z",
              "confirmationNumber": null,
              "notes": "Osaka-style okonomiyaki since 1945. Cook on the teppan grill at your table. Order the seafood mix and pork-mochi. No reservations — queue 30min before opening.",
              "details": {
                "address": "1-4-15 Dotonbori, Chuo Ward, Osaka 542-0071, Japan",
                "partySize": "2"
              }
            },
            {
              "type": "place",
              "title": "Dōtonbori Entertainment District",
              "time": "2026-07-09T09:00:00Z",
              "confirmationNumber": null,
              "notes": "The neon heart of Osaka. Glico Running Man sign is the iconic photo stop (south bank). Takoyaki crawl — try Kukuru, Wanaka, and Aizuya. Don't miss Hozenji Yokocho alley.",
              "details": {
                "address": "Dotonbori, Chuo Ward, Osaka 542-0071, Japan"
              }
            },
            {
              "type": "note",
              "title": "Osaka Food Must-Try List",
              "time": null,
              "confirmationNumber": null,
              "notes": null,
              "details": {
                "content": "🐙 Takoyaki — octopus balls: Kukuru in Dotonbori\n🥩 Kushikatsu — battered skewers: Daruma in Shinsekai (no double-dipping!)\n🍜 Ramen: Kinryu Ramen open 24hrs on Dotonbori\n🍣 Morning sushi: Kuromon Ichiba Market (9am–6pm)\n⚠️ Osaka people walk on the RIGHT side of escalators (opposite of Tokyo)"
              }
            }
          ]
        },
        {
          "date": "2026-07-09T00:00:00Z",
          "items": [
            {
              "type": "restaurant",
              "title": "Breakfast — Kuromon Ichiba Market",
              "time": "2026-07-09T22:00:00Z",
              "confirmationNumber": null,
              "notes": "The 'Osaka Kitchen' — 170 vendors in a covered arcade. Fresh uni, crab, and sushi for breakfast. Yamachou for tamagoyaki. Bring cash only. Stalls open from 9am, best before noon.",
              "details": {
                "address": "2-4-1 Nipponbashi, Chuo Ward, Osaka 542-0073, Japan",
                "partySize": "2"
              }
            },
            {
              "type": "cruise",
              "title": "Osaka Bay Sunset Cruise — Santa Maria",
              "time": "2026-07-09T08:00:00Z",
              "confirmationNumber": "SANTAMARIA-0709",
              "notes": "90-minute cruise on a replica of Columbus's ship. Departs Kaiyukan Pier. Pass under Sakishima Cosmo Tower and the Tempozan Bridge. Bar on board — try the Osaka Highball.",
              "details": {
                "cruiseLine": "Osaka Cruise",
                "shipName": "Santa Maria",
                "port": "Kaiyukan Pier, Osaka Bay",
                "cabin": "Open Deck"
              }
            },
            {
              "type": "activity",
              "title": "Universal Studios Japan",
              "time": "2026-07-10T00:00:00Z",
              "confirmationNumber": "USJ-EXPRESS-9921",
              "notes": "Express Pass 7 — skip lines for Harry Potter, Mario Kart, Hollywood Dream, and more. Wizarding World opens at 9am — go immediately on arrival. Butterbeer (cold) is the move.",
              "details": {
                "location": "2-1-33 Sakurajima, Konohana Ward, Osaka 554-0031, Japan",
                "duration": "5 hours"
              }
            },
            {
              "type": "journal",
              "title": "Osaka Energy",
              "time": null,
              "confirmationNumber": null,
              "notes": null,
              "details": {
                "content": "Osaka is everything Tokyo is not — looser, louder, more willing to laugh at itself. On the Dotonbori canal last night, a man in a full dragon costume was doing the worm to no music in particular, surrounded by absolutely nobody who thought this was unusual. The takoyaki from Kukuru was blistering hot and perfect. The Santa Maria cruise this morning was quietly beautiful — the industrial port giving way to open water, the city receding, everyone on the upper deck a little sunburned and happy."
              }
            },
            {
              "type": "note",
              "title": "USJ Pro Tips",
              "time": null,
              "confirmationNumber": null,
              "notes": null,
              "details": {
                "content": "🧙 Harry Potter World: go FIRST on park open — Forbidden Journey lines double by 10am\n🎮 Nintendo World: requires separate area reservation (lottery via USJ app)\n🍺 Butterbeer kiosk near Hogwarts — icy cold version is far better than hot\n🎢 Hollywood Dream backwards option — ask at the ride, limited availability\n📱 Download USJ app for live wait times"
              }
            }
          ]
        },
        {
          "date": "2026-07-10T00:00:00Z",
          "items": [
            {
              "type": "car",
              "title": "Return Toyota Alphard — Osaka Umeda",
              "time": "2026-07-10T22:30:00Z",
              "confirmationNumber": "NRC-4429201",
              "notes": "Return by 9:30am JST. Full tank required — ENEOS on Midosuji Ave, 400m from drop-off. ETC card must be returned separately at the counter.",
              "details": {
                "company": "Nippon Rent-A-Car",
                "pickupLocation": "Shinjuku Station South, Tokyo",
                "dropoffLocation": "Osaka Umeda Branch, 1-1-3 Umeda, Kita Ward, Osaka"
              }
            },
            {
              "type": "transport",
              "title": "Haruka Express to Kansai Airport (KIX)",
              "time": "2026-07-10T23:30:00Z",
              "confirmationNumber": null,
              "notes": "JR Pass valid. Departs Osaka Station (Umeda), arrives KIX Terminal 1 in 75 minutes. Allow 3 hours before departure for international check-in.",
              "details": {
                "transportType": "Train",
                "from": "Osaka Umeda Station",
                "to": "Kansai International Airport (KIX)"
              }
            },
            {
              "type": "flight",
              "title": "KIX → Los Angeles (LAX)",
              "time": "2026-07-11T03:00:00Z",
              "confirmationNumber": "ANA7831Z",
              "notes": "Departs 12:00 noon JST. ANA Business Class — lie-flat seat 4A. Lounge: ANA Suite Lounge on the departure level. Flight time: 10h 20min. Arrive LAX 7:20am PDT.",
              "details": {
                "airline": "ANA All Nippon Airways",
                "flightNumber": "NH106",
                "origin": "KIX",
                "destination": "LAX",
                "seat": "4A",
                "terminal": "1",
                "cabin": "Business",
                "duration": "10h 20m"
              }
            },
            {
              "type": "note",
              "title": "Airport Duty-Free Shopping List",
              "time": null,
              "confirmationNumber": null,
              "notes": null,
              "details": {
                "content": "KIX has excellent duty-free past security:\n🍫 Royce' chocolate — fresh nama chocolate (10 day shelf life, keep refrigerated)\n🍵 Ito En ceremonial matcha tin\n🥃 Nikka Whisky From The Barrel — hard to find outside Japan\n💄 SK-II Facial Treatment Essence — 30% cheaper than US retail\n🧸 Remaining kit-kat flavors: sakura, wasabi, sake, strawberry cheesecake\n⚠️ Liquids over 100ml must be in duty-free sealed bag for US customs"
              }
            },
            {
              "type": "journal",
              "title": "Last Morning — Sayōnara Japan",
              "time": null,
              "confirmationNumber": null,
              "notes": null,
              "details": {
                "content": "Ten days isn't enough. It's barely an introduction. But what an introduction. I've eaten some of the best food of my life — at a ¥33,000 sushi counter and at a ¥600 market stall, and both were worth every yen. I stood in 10,000 torii gates and in one bamboo grove at dawn and in front of a castle that Toyotomi Hideyoshi built with the ambition of conquering China. The train system runs on time to the second. The convenience stores are better than most restaurants back home. Japan is real in a way that makes other places feel slightly approximate. I'll be back."
              }
            }
          ]
        }
      ]
    }
    """#
}
