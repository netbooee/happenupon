# HappenUpon — App Store Copy

---

## App Name
HappenUpon

## Subtitle (30 chars max)
Travel Itinerary Planner

## Description (4000 chars max)

HappenUpon is the travel planner that keeps every detail of your trip in one place — flights, hotels, restaurants, activities, car rentals, cruises, and more — organized day by day, right in your pocket.

**Plan every trip, day by day**
Create trips and build a complete day-by-day itinerary. Add any type of booking: flights, hotels, car rentals, restaurants, activities, transport connections, cruises, or open-ended notes and journal entries. Everything is presented in a clean timeline so you always know what's next.

**Email Auto-Parse — paste, done**
Copy any booking confirmation email and HappenUpon extracts the details automatically using AI. Flight numbers, hotel addresses, confirmation codes, check-in times — no manual typing required.

**Secure Vault**
Store your passport number, Known Traveler Number (KTN/Global Entry), and airline loyalty program numbers in your device's encrypted Keychain storage. Your sensitive travel credentials are never uploaded to any server.

**PDF Export**
Share your itinerary with travel companions as a beautifully formatted PDF. Control exactly what's included — hide loyalty numbers and personal details for a clean shareable version.

**Backup & Restore**
Export any trip as a backup file you can save to iCloud Drive or share anywhere. Import it instantly if you switch devices or need to restore.

**Built for how you actually travel**
• 10 item types: Flight, Hotel, Car Rental, Restaurant, Activity, Transport, Cruise, Place, Note, Journal
• Day-by-day view with a timeline of every booking
• Tap any item to view full details, confirmation numbers, and notes
• Swipe to delete items you no longer need
• Emoji picker to personalize each trip

HappenUpon is free to use for up to 2 active trips. Upgrade to Pro for unlimited trips and Email Auto-Parse powered by HappenUpon's servers — no API key needed.

---

## Keywords (100 chars max — comma separated, no spaces after commas)
travel,itinerary,trip planner,vacation,flights,hotel,travel organizer,journey,booking,travel app

## Support URL
https://happenuponapp.netlify.app

## Privacy Policy URL
https://happenuponapp.netlify.app/privacy.html

## Marketing URL (optional)
https://happenuponapp.netlify.app

---

## Category
Primary: Travel
Secondary: Productivity

## Age Rating Questionnaire Answers
(Answer these in App Store Connect → App Information → Age Rating)

| Question | Answer |
|----------|--------|
| Made for Kids | No |
| Cartoon or fantasy violence | None |
| Realistic violence | None |
| Sexual content / nudity | None |
| Profanity or crude humor | None |
| Medical / treatment information | None |
| Alcohol, tobacco, drugs | None |
| Gambling | None |
| Horror / fear themes | None |
| Mature / suggestive themes | None |
| Unrestricted web access | None |
| Gambling and contests | None |

→ Result will be: **4+**

---

## App Privacy Questionnaire (App Store Connect → App Privacy)

**Do you collect data?** → Select these:

### Data NOT collected (select "No" or don't add):
- Name, Email, Phone, Address — Not collected
- Health & Fitness — Not collected  
- Financial Info — Not collected
- Location — Not collected (app uses MapKit for place search but does NOT access the user's GPS location)
- Contacts — Not collected
- User Content (photos) — Photos added to journal entries are stored ONLY on the user's device. Not uploaded.
- Browsing/Search History — Not collected
- Identifiers (Device ID, Advertising ID) — Not collected
- Diagnostics / Crash Data — Not collected

### Data that IS linked to the user (select these):
**None** — HappenUpon stores all data on-device only (SwiftData + Keychain). We do not operate any backend that receives user data.

**Third-party note for reviewer:** The Email Auto-Parse feature sends user-provided booking confirmation text to the Anthropic API for AI processing. This text is submitted by the user, used only to extract booking details, and is not retained by Anthropic beyond the API call per their policy. Free users may optionally provide their own Anthropic API key (stored in Keychain, never transmitted to us).

→ Select: **"We do not collect data from this app"**

---

## Review Notes for Apple

Dear Reviewer,

Thank you for reviewing HappenUpon.

**In-App Purchases:** The app includes three subscription/purchase options:
- Monthly Pro ($2.99/month)
- Yearly Pro ($19.99/year)  
- Lifetime Pro (one-time $39.99)

These unlock unlimited trips (free tier = 2 trips) and the Email Auto-Parse feature via our server proxy. You can test the free tier fully without purchasing.

**Email Auto-Parse:** Requires either a Pro subscription or the user's own Anthropic API key (entered in Settings → Email Auto-Parse). To test without a subscription, enter any text into the parse sheet — it will show an error if no key is configured, which is expected behavior.

**CloudKit Sharing:** The Trip Sharing feature requires iCloud sign-in and a real device (not available in Simulator). It is an optional feature and not required to evaluate the app.

**Sample Trip:** A sample "Japan Summer Adventure" trip is pre-loaded on first launch to demonstrate all item types. Users can explore and delete it at any time. It does not count against the 2-trip free limit.

**No Login Required:** The app requires no account creation. All data is stored locally on-device.

Contact: tony@martinez.dev (replace with real email)

---

## What's New (Version 1.0)
Initial release of HappenUpon — your personal travel itinerary planner. Plan trips day by day, store boarding passes and confirmation numbers, export itineraries as PDF, and keep your passport and loyalty numbers in encrypted storage.

---

## Screenshots Needed

### Required sizes:
1. **iPhone 6.9"** (iPhone 16 Pro Max — 1320 × 2868 px) — REQUIRED
2. **iPhone 6.5"** (iPhone 14 Plus / 15 Plus — 1284 × 2778 px) — REQUIRED  
3. **iPad 13"** (iPad Pro 13" — 2064 × 2752 px) — only if iPad supported

### Suggested screenshot content (5-6 screenshots):
1. **Trips list** — showing the Japan sample trip with the SAMPLE badge
2. **Day timeline** — showing a day packed with flights, hotel, restaurant items
3. **Item detail** — a flight or hotel item open showing confirmation number + details
4. **Email Auto-Parse sheet** — paste screen (even if showing the input state)
5. **Vault screen** — showing the secure vault fields (blur out any real data)
6. **PDF export / Export screen** — the export options sheet

### How to take them:
- Run in Simulator (iPhone 16 Pro Max for 6.9", iPhone 14 Plus for 6.5")
- File → Take Screenshot in Simulator, or Cmd+S
- Upload directly to App Store Connect
