# Handoff: HappenUpon — UI Modernization

## Overview

A polished redesign of the HappenUpon iOS travel-itinerary app. The redesign keeps everything strictly buildable in **SwiftUI** under iOS HIG, but lifts visual fidelity to feel premium and editorial:

- **Hero photo tiles** for the Trips List (full-bleed destination photos with gradient overlays and meta strips)
- **Refined Day view** with a richer day-pill scroller and a left-rail timeline of itinerary items
- **Item Edit forms** anchored by an at-a-glance hero (e.g. flight route card with airline mark + arc)
- **Wallet-style ID cards** for the Vault
- **Custom SF-Symbol-style monoline iconography** replacing emoji as system iconography (emoji is preserved only where it's the user's personal token — trip emoji, country flag)

## About the Design Files

The files in `prototype/` are **design references created in HTML/React**. They are *not* production code to copy. The task is to **recreate these designs in the existing SwiftUI codebase**, using:

- Native SwiftUI primitives (`List`, `Form`, `NavigationStack`, `.sheet`, `.toolbar`, `LazyVStack`, `ScrollView`)
- SF Symbols for tab/nav icons (the JSX has hand-rolled SVG equivalents — pick the closest SF Symbol name; suggestions below)
- The codebase's existing CloudKit / persistence / biometric stack
- Standard iOS 17/18/26 typography (`.largeTitle`, `.headline`, `.subheadline`, `.footnote`) — sizes below are guidance, but prefer Apple's text styles where they match

## Fidelity

**High-fidelity.** Final colors, spacing, type weights, geometry, and component composition are all settled. Hex values, radii, paddings, and shadow specs below are exact. Layout numbers were drawn at 402pt × 874pt (iPhone 17 Pro device width). The prototype is interactive — tap into each screen to inspect behavior and animation timing.

To preview the prototype: open `prototype/HappenUpon Redesign.html` in a browser. The bottom tab bar navigates between top-level screens. A **Tweaks** panel (toggleable; top-right) lets you switch palette, day-view layout, and deep-link directly into the flight editor and paywall.

---

## Design Tokens

### Palettes

The prototype ships **three palettes**. **Dusk** is the default — warm cream surfaces with a sunset coral accent. Tide (cool blue) and Classic (stock iOS blue on `#F2F2F7`) are alternates exposed as a runtime toggle; in SwiftUI, model these as a `Theme` enum bound to `@AppStorage("theme")`.

#### Dusk (default)

| Token       | Value     | Notes                              |
|-------------|-----------|------------------------------------|
| `bg`        | `#F5F1EA` | App chrome background (warm cream) |
| `surface`   | `#FFFFFF` | Card / row background              |
| `surfaceAlt`| `#FAF7F2` | Inset wells (input fields)         |
| `ink`       | `#1A1816` | Primary text                       |
| `ink2`      | `#5C544A` | Secondary text                     |
| `ink3`      | `#9E978C` | Tertiary text / placeholders       |
| `divider`   | `rgba(26,24,22, 0.07)` | Hairlines                |
| `accent`    | `#C5573D` | Dusk coral — buttons, focused state, key actions |
| `accentSoft`| `#FBE9E3` | Tinted backgrounds (badges, fills) |
| `onAccent`  | `#FFFFFF` | Text on accent fills               |

#### Tide

| Token       | Value     |
|-------------|-----------|
| `bg`        | `#EEF1F4` |
| `surface`   | `#FFFFFF` |
| `surfaceAlt`| `#F6F8FB` |
| `ink`       | `#0E1726` |
| `ink2`      | `#475569` |
| `ink3`      | `#94A3B8` |
| `divider`   | `rgba(15,23,42, 0.07)` |
| `accent`    | `#1F5FBF` |
| `accentSoft`| `#E1ECFB` |

#### Classic (stock iOS)

| Token       | Value     |
|-------------|-----------|
| `bg`        | `#F2F2F7` |
| `surface`   | `#FFFFFF` |
| `surfaceAlt`| `#F8F8FB` |
| `ink`       | `#000000` |
| `ink2`      | `#3C3C43` |
| `ink3`      | `rgba(60,60,67, 0.6)` |
| `divider`   | `rgba(60,60,67, 0.18)` |
| `accent`    | `#007AFF` |
| `accentSoft`| `#E1EFFE` |

### Item-Type Tints

Each itinerary item type has a `{ bg, fg }` pair used for tinted icon chips, the timeline rail dot, and the stack-layout accent stripe. Same across palettes.

| Type        | bg        | fg        |
|-------------|-----------|-----------|
| flight      | `#E3EEFB` | `#2A6FBF` |
| hotel       | `#F8E1E8` | `#B73864` |
| restaurant  | `#FBEAD2` | `#A86619` |
| activity    | `#E9E0F5` | `#6A45A8` |
| car         | `#DEEFE2` | `#2E7D4A` |
| transport   | `#DDEEEE` | `#1F7878` |
| cruise      | `#DBE9F4` | `#345D8B` |
| note        | `#EFECE6` | `#5C544A` |
| place       | `#F8DEDA` | `#B0432F` |
| journal     | `#F2E9D8` | `#7A6238` |
| event       | `#E5E7F5` | `#3F4DA8` |
| checklist   | `#E1F0E6` | `#357A4F` |

### Typography

System (SF Pro). Use Apple's text styles where they match; explicit sizes below are reference values from the prototype.

| Role                  | Size / Weight   | Tracking | SwiftUI style              |
|-----------------------|-----------------|----------|----------------------------|
| Large title           | 34 / 700        | -0.7     | `.largeTitle.bold()`       |
| Hero overlay          | 28–30 / 700     | -0.6     | custom — `.system(size: 28, weight: .bold)` |
| Section title         | 22–24 / 700     | -0.4     | `.title2.bold()`           |
| Item title            | 16–17 / 600     | -0.2     | `.headline`                |
| Body                  | 15 / 400        |  0       | `.body`                    |
| Secondary body        | 13–14 / 400–500 |  0       | `.subheadline`             |
| Eyebrow / cap         | 11 / 700 UPPER  | +0.12em  | `.caption.bold()` + kerning|
| Numeric / time        | 12–22 / 500–700 | tabular  | `.monospacedDigit()`       |

### Geometry

| Token              | Value        |
|--------------------|--------------|
| Card radius        | 18 pt        |
| Hero card radius   | 22–26 pt     |
| Pill / chip radius | 999 pt       |
| Icon chip radius   | 10–12 pt     |
| ID card radius     | 18 pt        |
| Sheet top radius   | 24 pt        |
| Device frame radius| 54 pt (frame only — content lives inside the safe area) |

### Spacing

| Token       | px |
|-------------|----|
| Gutter      | 16 |
| Card pad-x  | 14–18 |
| Card pad-y  | 12–14 |
| Section eyebrow margin (top) | 20 |
| Section eyebrow margin (bottom) | 8 |
| Inter-card gap | 10–12 |

### Shadows

- **Subtle card**: `0 1px 2px rgba(0,0,0,0.03), 0 0 0 0.5px rgba(0,0,0,0.04)`
  - In SwiftUI, a 1pt-radius `.shadow` plus a hairline `.overlay(RoundedRectangle.stroke)` reproduces this best.
- **Hero card**: `0 1px 2px rgba(0,0,0,0.04), 0 12px 30px rgba(0,0,0,0.08), 0 0 0 0.5px rgba(0,0,0,0.04)`
- **Floating tab bar**: `0 8px 24px rgba(0,0,0,0.08), 0 0 0 0.5px rgba(0,0,0,0.04)` + glass material backdrop.
- **Floating FAB**: `0 8px 20px rgba(0,0,0,0.18)`
- **Active day pill**: `0 6px 16px rgba(0,0,0,0.12)` plus 2pt lift.

---

## Screens

### 1. Trips List (`TripsScreen`)

**Purpose**: The home of the app. Surfaces the currently-active trip prominently, lists upcoming trips with countdown context, and tucks past trips into a compressed list.

**Layout** (top to bottom):

1. **Large title row** — "Trips" 34/700, two trailing 38pt circular icon buttons (`inbox` for email import; `plus` for new trip). Top padding 54pt, bottom 14pt.
2. **Pro nudge** (only when on free tier with limit reached) — 16pt-radius card, accent-soft background, sparkle icon chip on left, two-line copy, chevron. Tap → opens paywall sheet.
3. **`NOW` eyebrow** (11/700, uppercase, tracked) — only renders when a trip is currently in-progress.
4. **Featured "Now" hero card** — 270pt-tall full-bleed photo + 14pt-padded count strip below:
   - Photo: 26pt-radius rounded corners (top + bottom), `objectFit: cover`, gradient overlay
     `linear-gradient(180deg, rgba(0,0,0,0.32) 0%, transparent 25%, transparent 55%, rgba(0,0,0,0.72) 100%)`
   - Top-left **live pill** (glass material, white-on-dark): `● TODAY · DAY {n} OF {total}` — 11/600, tracked +0.1em. Green dot is `#43d471` with 8px glow.
   - Top-right **location chip**: glass material `rgba(0,0,0,0.32)` + blur, white 12/500, "📍 {location}".
   - Bottom title block: trip emoji (22pt) + trip name (30/700, white, tracked -0.6), then date range (14/500, opacity 0.88) underneath.
   - Count strip below the photo: 4 columns, each `{icon} {count}` row + caps label. 14pt monoline type icon + 15/600 tabular-num count + 10.5pt label ("flights", "stays", "dining", "plans"). Separated from photo by hairline divider.
5. **`UPCOMING · {n}` eyebrow** + a `See all` trailing accent link (13/500).
6. **Upcoming cards** — 175pt-tall photo cards, 22pt radius. Same gradient pattern but lighter on top, full at bottom. Pills:
   - Top-left **countdown** in white-on-paper pill: "in {n} days" (or "Tomorrow"). 11/600 ink-on-white.
   - Top-right optional `SAMPLE` badge: same shape, amber text.
   - Bottom title: emoji (17pt) + name (22/700) + date range (13/500, opacity 0.9).
   - Meta strip below photo: 10pt vertical padding, type icons + counts in a horizontal row, terminating in a chevron.
7. **`PAST · {n}` eyebrow**.
8. **Past list** — one `HuCard` containing rows. Each row: 56pt square photo thumbnail (12pt radius) + name with emoji prefix (16/600) + date range subline (13/9E978C). 10pt vertical padding. Hairline dividers between rows.

**Behavior**:
- Tap any trip → push `TripDetail`.
- Tap pro nudge or sparkle button in Settings → present paywall sheet.
- Pull-to-refresh on the list re-syncs CloudKit (existing behavior).

**SwiftUI hints**:
- Top-level: `ScrollView { LazyVStack(spacing: 0) { ... } }` with `safeAreaInset(edge: .bottom)` for the floating tab bar.
- Use `.scrollContentBackground(.hidden)` and set the scroll background to `bg` color.
- The Now hero is one `VStack` inside a `RoundedRectangle(cornerRadius: 26)` mask with `.background(AsyncImage)`. Use `.overlay` for the gradient and pills.
- For the count strip, a `HStack(spacing: 0) { ForEach { … }.frame(maxWidth: .infinity) }` keeps four columns evenly spaced.

---

### 2. Trip Detail / Day View (`TripDetail`)

**Purpose**: Shows the itinerary for one trip, focused on a single selected day.

**Layout** (absolute-positioned for the photo/panel overlap effect):

1. **Hero strip**, 240pt tall, full-bleed destination photo with gradient
   `linear-gradient(180deg, rgba(0,0,0,0.42) 0%, transparent 30%, transparent 50%, rgba(0,0,0,0.6) 100%)`.
   - Top nav row at `y: 54pt`: back chevron (glass dark) on the left; `addUser`, `share`, `more` glass-dark buttons on the right.
   - Title overlay at `bottom: 56pt`: caps eyebrow "{location}" (11/600, tracked +0.1em, opacity 0.85), then a row with emoji (22pt) + name (28/700, white, tracked -0.5), then date range + day count (13/500, opacity 0.85).
2. **Content panel** rises to `y: 224pt` (overlapping the hero by 16pt to create a rounded-top sheet effect). 24pt top radius, soft `0 -8px 24px rgba(0,0,0,0.06)` shadow.
3. **Day pill scroller** — horizontal `ScrollView(.horizontal)` with day cards:
   - Each pill 58 × 74pt, 16pt radius, surface background.
   - Active pill: filled with `accent`, white text, scaled-up 2pt with `0 6px 16px rgba(0,0,0,0.12)` shadow.
   - Pill content: weekday cap (10/600, tracked, uppercase, opacity 0.5 inactive / 0.85 active) → day number (22/700, tabular) → month cap (9.5/600, tracked). A 14 × 4 pt rounded marker bar at the bottom signals "has items today" (more saturated when active).
4. **Day header line** — "Day {n} · {weekday}, {month} {day}" (17/600) and a right-aligned "{n} plans" count (12/500, ink3).
5. **Item list** — three available layouts, controlled by user preference (see Tweaks). All three render the same item content; differ only in visual structure.

#### Day-view layout: Timeline (default)

Left **time rail column** (56pt wide):
- Time text: HH:MM (12/600, tabular, ink) + AM/PM (10, ink3) on a second line. Or "ALL DAY" eyebrow when item has no time.
- Optional duration line below time (10, ink3, "2h").
- A 10pt circle dot in the type's `fg` color sits 7pt right of the column, 18pt from item top, with a 2pt `bg`-colored ring so it appears notched into the rail.
- A 2pt vertical hairline (`divider`) connects dots through `bottom: -16pt` of the item, except on the last item.

Right **item card**:
- 16pt radius, surface bg, 12pt padding, subtle card shadow.
- `HStack` of: type chip (36pt, 11pt radius, tinted) + title block.
- Title (16/600, ink, tracked -0.2) → tinted sub-line in the type's `fg` color (13/500) → location (13, ink2) → 6pt gap → summary (13, ink2, text-wrap: pretty, line-height 1.4).

#### Day-view layout: Stack

- Full-width card, 18pt radius, surface bg, 14pt h-padding.
- Left edge: 3pt colored stripe in the type's `fg` (full-height).
- Header row: small type chip (32pt) + caps `TYPE` label in `fg` color (11/700, tracked 0.1em) + spacer + time (12/600, tabular, ink).
- Title (17/600, tracked -0.3) → location (13, ink2) → summary (13, ink2).

#### Day-view layout: Grouped (part-of-day)

- Three sticky sections — `MORNING` / `AFTERNOON` / `EVENING` / `ALL DAY` — render only if non-empty.
- Section header: 11/700 caps, ink3, tracked 0.12em, 12pt top / 6pt bottom pad, 22pt h-pad.
- Items render in the "Stack" style below each header.

**Floating add button** (FAB): 52pt circular, `accent` fill, `plus` icon, `right: 20, bottom: 110` (clears tab bar), `0 8px 20px rgba(0,0,0,0.18)` shadow.

**Behavior**:
- Tap a day pill → switch displayed day with a 0.15s spring; scroll active pill into view (offset -30pt).
- Tap an item → present `Edit{Type}` sheet (Flight, Hotel, Restaurant, Activity, etc.).
- Tap FAB → action sheet of item types to add.
- Back button pops to Trips list.

**SwiftUI hints**:
- Geometry-Reader-free: use `ScrollView` for the day pills inside a fixed-height container, and a `LazyVStack` for items.
- The day pill `ScrollView` should use `.scrollTargetBehavior(.viewAligned)` on iOS 17+ for snap.
- For the time rail, use `HStack(alignment: .top, spacing: 14) { VStack { … }.frame(width: 56) ; itemCard }`. The dot is an `.overlay` aligned to `.trailing`. The rail line uses a `Rectangle().frame(width: 2)` between successive items, or render once as a continuous overlay positioned by `.alignmentGuide`.
- Hero/photo overlap: place the photo with `.zIndex(0)` and the content panel with `.zIndex(1)` over a `ZStack`; or use a `.background(alignment: .top)` photo and `.safeAreaInset(edge: .top)` for the panel offset.

---

### 3. Item Detail — Edit Flight (`FlightDetail`)

Presented as a **modal sheet** (`.sheet`), 94% screen height, with grabber.

**Layout**:

1. **Header bar** — "Cancel" (accent, 17/400), centered title "Edit Flight" (16/600), pill "Save" button (accent fill, 14/600, 7×14pt padding, 999 radius).
2. **Hero route card** — 22pt radius, dark navy gradient `linear-gradient(135deg, #1a2a44, #2e5b9b)`, white text:
   - Decorative dashed arc SVG curving from origin dot to destination dot, opacity 0.35.
   - Airline row: 32pt rounded badge with `airlineCode` (white bg, ink text, 13/700) + airline name (13/600) + flight number (11, opacity 0.7) + duration pill on the right ("11h 25m" in `rgba(255,255,255,0.18)` background, 11/600 tracked).
   - Origin/destination row: `LAX` and `NRT` codes at 38/700 tracked -1, city names + times below at 12/0.78 opacity and 11/0.65 opacity. A center `airplane` icon at 22pt. Display "+1" subtly next to destination date if it crosses midnight.
3. **Schedule section** — eyebrow "SCHEDULE" + grouped card with two rows: "Set departure time" (toggle) + "Departure" (pill button showing "2:00 PM").
4. **Flight Details section** — fields:
   - Airline (text input)
   - Flight # (text input)
   - From / → / To (horizontal split row)
   - Seat / Cabin (horizontal split row)
   Each field is a vertically stacked `caps label` + `value` pair; hairline divider between rows.
5. **Confirmation section** — single field "Confirmation #".
6. **Notes section** — single text-area card with multi-line free text.

**Differences from current screenshot**:
- Removed the duplicated emoji header line ("✈️ LAX → Tokyo Narita (NRT)") in favor of the route card.
- The current screen renders seat and cabin as two raw lines ("12A" and "B") with no labels — replaced with a single labeled row showing "Seat: 12A · Cabin: Business".
- Caps eyebrow labels above each input make the form scannable.

**Apply the same pattern to other item types** (Hotel, Restaurant, Car, Cruise, Activity, etc.) by swapping the hero card:
- **Hotel**: map preview thumbnail + check-in/out dates + nights count, accent gradient using `hotel` tint.
- **Restaurant**: cuisine pill + party size + reservation time, `restaurant` tint.
- **Activity / Place**: map preview + duration + "open now" indicator.
- **Car**: pickup → return locations, vehicle class, total days.

---

### 4. Vault (`VaultScreen`)

**Layout**:
1. **Large title** "Vault" + trailing `faceid` and `plus` glass icon buttons.
2. **Security strip** — `surfaceAlt` card, 14pt h-pad, lock icon + "Encrypted in iCloud Keychain · unlocked with Face ID" (13/500, ink2).
3. **`IDENTITY` eyebrow** + `Edit` link.
4. **ID card stack** — three vertical cards, 18pt radius, each with a custom gradient:
   - **US Passport** — `linear-gradient(135deg, #2A3D5C, #4A6DA8)` (deep blue).
   - **TSA PreCheck / KTN** — `linear-gradient(135deg, #6A4A8E, #A47EC9)` (violet).
   - **Global Entry** — `linear-gradient(135deg, #1F5040, #4A8E73)` (forest green).
   Each card: 30pt glassy icon chip top-left + title (14/600) + subtitle (11, opacity 0.7) + meta number (18/600, tracked 1, tabular) on the bottom row. A decorative 140pt circle (rgba 0.08 white) drifts off the top-right corner.
5. **`AIRLINE MILES` / `HOTELS` / `CAR RENTAL` / `EMERGENCY CONTACTS` eyebrows**, each with `Add` action, each followed by a grouped card.
6. **Program row**: 36pt monogram chip with airline/hotel initials (`UA`, `MB`, `HZ` etc.) on `surfaceAlt`, then name (15/600) + status line ("Gold · ••• 1042", 12, ink2), trailing chevron.
7. **Contact row**: 36pt circular `user` icon avatar + name + relationship/phone line.

**Behavior**:
- Tap an ID card → present full-screen detail sheet showing the document (expiry, country, full number revealed via Face ID re-auth if more than N minutes since unlock).
- Tap a program row → edit detail.
- `Add` chips open type-specific add flows.

**SwiftUI hints**:
- The ID stack is a `VStack(spacing: 10)`. Each card is `.background(LinearGradient(...))` in a `RoundedRectangle(cornerRadius: 18)`.
- Bind biometric unlock state to `@State var unlocked: Bool` driven by `LAContext`. While locked, render numbers redacted as `••• ••••` and show a centered "Unlock with Face ID" button overlay.

---

### 5. Settings (`SettingsScreen`)

**Layout**:
1. Large title "Settings".
2. **Pro upsell card** — full-bleed gradient (`accent → oklch(0.5 0.12 25)`), `Sparkle` icon + "HAPPENUPON PRO" eyebrow + headline "Unlimited trips, email auto-parse, and more." + glass "See plans" chip.
3. **Sections** (each a `HuCard` of `HuSettingsRow`s):
   - **Account** — Your account / Subscription / Restore purchases.
   - **Parsing** — OpenAI API key / Auto-parse model.
   - **Appearance** — Appearance (light/dark/system) / Map style.
   - **About** — Privacy / Terms & licenses.
4. Footer: app name, version, "Made with care" (12, ink3, centered).

Each settings row: 30pt rounded icon chip (`surfaceAlt` bg, mono icon at 17pt) + label (16) + optional detail value (14, ink3) + chevron.

**SwiftUI hints**: native `Form { Section { ... } }` with `.listStyle(.insetGrouped)` matches this structure 1:1.

---

### 6. Paywall (sheet)

**Layout**:
1. Top-right close button (32pt circular, `surfaceAlt` bg, ink2 close icon).
2. **64pt gradient sparkle icon** (accent gradient, 18pt radius).
3. Headline: "Travel without limits." (30/700, tracked -0.6).
4. Subhead: "Unlimited trips, automatic booking parsing, document vault, and PDF export." (15, ink2, 1.4 line-height, wrap pretty).
5. **3 plan cards** stacked vertically, 16pt radius, surface bg. Each card:
   - 22pt circular radio dot on left (accent stroke; accent fill + white check when selected; `0 0 0 4px accent22` selection ring + 1.5pt accent border on the card itself).
   - Title (17/600) with optional `BEST VALUE` pill (accent fill, 9.5/700, tracked 0.08em) inline.
   - Subtitle (13, ink3).
   - Price (18/700, tracked -0.3) right-aligned.
   - Default selection: **Yearly**.
6. **Feature list card** below the plans: each row has a 20pt accent-soft circle with an accent check, followed by feature text.
7. **Sticky CTA** in a top-bordered footer: full-width pill button, accent fill, 16/700, "Start free 7-day trial". Below, tiny fineprint: "Auto-renews · cancel anytime in Settings · restore purchases".

**Behavior**:
- Tapping a plan card updates the selection state with a spring.
- CTA initiates StoreKit purchase for the selected product.

**SwiftUI hints**: use `.presentationDetents([.large])` + `.presentationDragIndicator(.visible)`. Build plan rows as `Button` styled to match the card; bind selection to `@State var plan: PlanID`.

---

### 7. Gallery (`GalleryScreen`)

Three trip thumbnail rows, each 140pt-tall full-bleed photo with bottom-aligned overlay: emoji + trip name (18/700) + "{n} photos" (12, opacity 0.85). On tap → push grid of that trip's photos (use the codebase's existing photo grid component).

---

### 8. Tab Bar

A **floating glass-material pill** at the bottom of the screen — 14pt h-margin, 8pt v-margin from the home indicator, 26pt radius. Background: `rgba(255,255,255,0.78)` with `backdrop-filter: blur(20px) saturate(180%)`. The transparent-to-`bg` linear-gradient mask below the pill ensures it visually separates from scrolled content.

Four tabs: Trips (`paperplane`/✦), Gallery (`photo`), Vault (`lock`), Settings (`gearshape`). Each tab: 24pt icon + 10.5pt label. Active state swaps to the filled icon variant, label and icon turn `accent`, weight bumps from 500 to 600.

**SF Symbol suggestions** (replace the custom SVGs in production):
- Trips → `paperplane.fill` / `paperplane`
- Gallery → `photo.stack.fill` / `photo.stack`
- Vault → `lock.fill` / `lock`
- Settings → `gearshape.fill` / `gearshape`
- Flight item → `airplane`
- Hotel → `building.2.fill`
- Restaurant → `fork.knife`
- Activity → `figure.walk` or `ticket`
- Car → `car.fill`
- Transport → `tram.fill` or `bus.fill`
- Cruise → `ferry.fill`
- Note → `note.text`
- Place → `mappin.and.ellipse`
- Journal → `book.closed`
- Event → `calendar`
- Checklist → `checklist`
- KTN/Shield → `checkmark.shield.fill`
- Globe / Global Entry → `globe.americas.fill`
- Passport → `person.text.rectangle.fill`
- Sparkle → `sparkles`

---

## Interactions & Animation

| Interaction                       | Spec                                              |
|-----------------------------------|---------------------------------------------------|
| Day pill switch                   | spring 0.15s; active pill lifts 2pt + shadows up  |
| Tab switch                        | no transition (instant), only icon-fill swap      |
| Sheet present                     | iOS default; `.presentationDetents([.large])`     |
| Item card tap                     | `.scaleEffect(0.97).opacity(0.9)` on press       |
| Toggle in form                    | system toggle (green `#34c759` track)             |
| Plan-card selection (paywall)     | 0.18s spring on border + glow ring                |

---

## State Management

| State                          | Scope        | Persistence                  |
|--------------------------------|--------------|------------------------------|
| Selected tab                   | App          | none                         |
| Open trip                      | App / Nav stack | `NavigationStack` path    |
| Selected day index             | TripDetail   | none (resets on re-open)     |
| Day-view layout preference     | User pref    | `@AppStorage("dayLayout")`   |
| Theme (Dusk / Tide / Classic)  | User pref    | `@AppStorage("theme")`       |
| Paywall plan selection         | Local        | none                         |
| Vault unlock state             | Vault scope  | invalidates after 5 min idle |
| Tweaks-style preview state     | Removed in production — only in prototype |

---

## Assets

The prototype uses **Unsplash photo URLs** for destination heroes (`HU_PHOTOS` in `prototype/happen-data.jsx`). In production:

- Implement an Unsplash-fetch helper keyed off the trip's destination string with a `?w=900&auto=format&fit=crop&q=70` query. Cache results to disk.
- Allow the user to override the auto-suggested photo by tapping the hero (long-press → "Replace photo", presenting the photo picker).
- Fall back to a tasteful diagonal gradient placeholder (the prototype uses `oklch(0.55 0.12 H)` → `oklch(0.35 0.08 H+30)` where H is a hue derived from the destination string).
- Store the chosen photo URL (or local `Asset`) on the `Trip` record. Sync via CloudKit `CKAsset` for shared trips.

All icons are hand-rolled monoline SVGs in the prototype — **replace with SF Symbols** in production (mapping listed under Tab Bar above). Match the prototype's stroke weight by using `.symbolRenderingMode(.monochrome)` with `.fontWeight(.medium)`.

---

## Files

The reference prototype is composed of these files (under `prototype/`):

- `HappenUpon Redesign.html` — entry point. Open in a browser.
- `happen-app.jsx` — top-level App, routing, Tweaks panel wiring.
- `happen-data.jsx` — sample data (trips, days, items, vault, flight).
- `happen-icons.jsx` — monoline icon set with SF-Symbol equivalents.
- `happen-ui.jsx` — design tokens (palettes, type tints) + shared UI primitives (nav, eyebrow, tab bar, photo, card, row, type chip).
- `happen-trips.jsx` — Trips list with hero tiles.
- `happen-trip-detail.jsx` — Trip Detail / Day view with three layout modes.
- `happen-screens.jsx` — Flight editor sheet, Vault, Settings, Paywall, Gallery.
- `ios-frame.jsx` — iPhone device frame chrome (status bar, dynamic island, home indicator).
- `tweaks-panel.jsx` — runtime preview controls (not part of production app).

---

## Implementation Order (Suggested)

1. **Design tokens** — define the `Theme` struct (Dusk/Tide/Classic), item-type tint map, and a `T` environment value. Wire `@AppStorage("theme")` to drive it.
2. **Tab bar + routing** — replace the existing tab bar with the floating-glass version. Hook up the four tabs.
3. **Trips List** — hero tile card components, then the now/upcoming/past sections.
4. **Trip Detail** — hero strip + day pill scroller + timeline layout (default). Stack & grouped layouts can ship in a follow-up.
5. **Item Edit sheets** — apply the hero-card pattern, starting with Flight.
6. **Vault** — ID-card stack + program rows.
7. **Settings + Paywall** — straight ports of the spec above.
8. **Gallery** — simple thumbnail grid.

---

## Open Questions / Recommendations

- **Dark mode** — the prototype is light-only. Each palette should have a dark variant; suggest deriving via `Color(light:dark:)` and selecting an inverted ink scale + a slightly desaturated accent.
- **Empty states** — not designed. Trips List with zero trips should show a centered "Plan your first trip" CTA with the same accent gradient as the Pro card.
- **Long titles** — trip names truncate with `…` at the end. Prototype assumes one-line titles up to ~24 characters at the hero size.
- **Localization** — date format strings are en-US (`May 22 – 29, 2026`). Production should use `Date.FormatStyle` with the user's locale.
- **CloudKit shared trip indicator** — add a "Shared with N" chip to the trip card top-right when applicable; not yet designed but the slot exists (top-right of the now-hero pill).
