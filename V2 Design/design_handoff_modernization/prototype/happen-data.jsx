// Sample data — destinations, trips, items.
// Unsplash photo IDs chosen for known travel destinations.

const HU_PHOTOS = {
  tokyo:    'https://images.unsplash.com/photo-1540959733332-eab4deabeeaf?w=900&auto=format&fit=crop&q=70',
  kyoto:    'https://images.unsplash.com/photo-1545569341-9eb8b30979d9?w=900&auto=format&fit=crop&q=70',
  mallorca: 'https://images.unsplash.com/photo-1583422409516-2895a77efded?w=900&auto=format&fit=crop&q=70',
  nashville:'https://images.unsplash.com/photo-1545419913-775e3e82c7db?w=900&auto=format&fit=crop&q=70',
  lisbon:   'https://images.unsplash.com/photo-1555881400-74d7acaacd8b?w=900&auto=format&fit=crop&q=70',
  iceland:  'https://images.unsplash.com/photo-1490650404312-a2175773bbf5?w=900&auto=format&fit=crop&q=70',
  morocco:  'https://images.unsplash.com/photo-1539020140153-e479b8c5b6a8?w=900&auto=format&fit=crop&q=70',
};

const HU_TRIPS = [
  {
    id: 'nashville',
    name: 'Nashville',
    emoji: '🎸',
    photo: HU_PHOTOS.nashville,
    start: 'May 22',
    end: 'May 29, 2026',
    range: 'May 22 – 29, 2026',
    days: 8,
    currentDay: 1, // today
    bucket: 'now',
    counts: { flight: 2, hotel: 1, restaurant: 5, activity: 4 },
    location: 'Tennessee, USA',
  },
  {
    id: 'mallorca',
    name: 'Mallorca',
    emoji: '🇪🇸',
    photo: HU_PHOTOS.mallorca,
    start: 'Jun 1',
    end: 'Jun 10, 2026',
    range: 'Jun 1 – 10, 2026',
    days: 10,
    bucket: 'upcoming',
    counts: { flight: 2, hotel: 2, restaurant: 6, activity: 3 },
    location: 'Balearic Islands',
    daysAway: 10,
  },
  {
    id: 'japan',
    name: 'Japan Summer',
    emoji: '🗾',
    photo: HU_PHOTOS.tokyo,
    start: 'Jun 30',
    end: 'Jul 9, 2026',
    range: 'Jun 30 – Jul 9, 2026',
    days: 10,
    bucket: 'upcoming',
    sample: true,
    counts: { flight: 2, hotel: 3, restaurant: 9, activity: 7 },
    location: 'Tokyo · Kyoto · Osaka',
    daysAway: 39,
  },
  {
    id: 'lisbon',
    name: 'Lisbon',
    emoji: '🇵🇹',
    photo: HU_PHOTOS.lisbon,
    range: 'Mar 14 – 21, 2026',
    days: 8,
    bucket: 'past',
    counts: { flight: 2, hotel: 1, restaurant: 7, activity: 4 },
    location: 'Portugal',
  },
  {
    id: 'iceland',
    name: 'Iceland Ring Road',
    emoji: '🌋',
    photo: HU_PHOTOS.iceland,
    range: 'Sep 4 – 14, 2025',
    days: 11,
    bucket: 'past',
    counts: { flight: 2, hotel: 5, restaurant: 4, activity: 8 },
    location: 'Reykjavík + Ring',
  },
];

// Day 2 of the Japan trip (used in trip-detail view)
const HU_DAYS = [
  { idx: 1, weekday: 'Tue', day: 30, month: 'Jun', count: 1 },
  { idx: 2, weekday: 'Wed', day: 1,  month: 'Jul', count: 5 },
  { idx: 3, weekday: 'Thu', day: 2,  month: 'Jul', count: 4 },
  { idx: 4, weekday: 'Fri', day: 3,  month: 'Jul', count: 3 },
  { idx: 5, weekday: 'Sat', day: 4,  month: 'Jul', count: 4 },
  { idx: 6, weekday: 'Sun', day: 5,  month: 'Jul', count: 2 },
  { idx: 7, weekday: 'Mon', day: 6,  month: 'Jul', count: 3 },
  { idx: 8, weekday: 'Tue', day: 7,  month: 'Jul', count: 2 },
];

const HU_ITEMS = {
  2: [
    {
      id: 'note1', type: 'journal',
      title: 'Arrival in Tokyo',
      summary: 'The moment the plane banked over Tokyo Bay and I saw the city sprawl in every direction — millions of lights below us.',
      time: null,
    },
    {
      id: 'tr1', type: 'transport',
      title: 'Narita Express to Shinjuku',
      sub: 'Train · JR Pass',
      where: 'Narita Airport T1 → Shinjuku Station',
      summary: 'Platform 1, basement of arrivals terminal. ~90 min. Luggage in overhead racks.',
      time: '21:30', timeLabel: '9:30 PM', dur: '1h 30m',
    },
    {
      id: 'h1', type: 'hotel',
      title: 'Park Hyatt Tokyo',
      sub: 'Check-in · Conf PHT-88321',
      where: '3-7-1-2 Nishi-Shinjuku, Tokyo',
      summary: 'Floors 39–52, Shinjuku Park Tower. Ask for a Mt. Fuji room (west side). Pool on 47F. New York Bar on 52F.',
      time: '23:30', timeLabel: '11:30 PM',
    },
    {
      id: 'r1', type: 'restaurant',
      title: 'Sushi Yoshitake',
      sub: '2 guests · Omakase',
      where: '6F, 9-7-4 Ginza, Chuo-ku, Tokyo',
      summary: '3 Michelin stars. ¥33,000 pp. 8 counter seats. No strong perfumes. Pair with sake flight (+¥8,000).',
      time: '19:00', timeLabel: '7:00 PM', dur: '2h',
    },
    {
      id: 'p1', type: 'place',
      title: 'Shinjuku Gyoen National Garden',
      sub: 'Park · ¥500 entry',
      where: '11 Naitomachi, Shinjuku, Tokyo',
      summary: 'One of Tokyo\'s largest parks — perfect antidote to jet lag. French, English and Japanese sections.',
      time: '14:00', timeLabel: '2:00 PM', dur: '2h',
    },
  ],
};

const HU_FLIGHT = {
  airline: 'Japan Airlines',
  airlineCode: 'JL',
  flightNo: 'JL062',
  origin: { code: 'LAX', city: 'Los Angeles', time: '14:00', date: 'Jun 30' },
  dest:   { code: 'NRT', city: 'Tokyo Narita', time: '18:25', date: 'Jul 1' },
  duration: '11h 25m',
  seat: '12A',
  cabin: 'Business',
  conf: 'JAL7742X',
  notes: 'Check in at least 3 hours early. Terminal B international departures. Lounge access with Priority Pass — Qantas International Lounge, Level 4.',
};

const HU_VAULT = {
  identity: [
    { kind: 'ktn',      label: 'Known Traveler #',  detail: '••• 4821',   icon: 'shield' },
    { kind: 'globe',    label: 'Global Entry',      detail: 'PASSID 9921', icon: 'globe' },
    { kind: 'passport', label: 'US Passport',       detail: 'Exp 2031',    icon: 'passport' },
    { kind: 'redress',  label: 'Redress Number',    detail: '••• 7783',   icon: 'shield' },
  ],
  airline: [
    { name: 'United MileagePlus',   detail: 'Gold · ••• 1042', initials: 'UA' },
    { name: 'Delta SkyMiles',       detail: 'Silver · ••• 8821', initials: 'DL' },
    { name: 'JAL Mileage Bank',     detail: '••• 3318', initials: 'JL' },
  ],
  hotel: [
    { name: 'Hyatt World of Hyatt', detail: 'Explorist · ••• 7720', initials: 'WH' },
    { name: 'Marriott Bonvoy',      detail: 'Gold · ••• 4490', initials: 'MB' },
  ],
  car: [
    { name: 'Hertz Gold Plus',      detail: 'Five Star · ••• 2210', initials: 'HZ' },
  ],
  contacts: [
    { name: 'Sam Park',  detail: 'Spouse · +1 (415) ••• 2231' },
    { name: 'Dr. Ng',    detail: 'Physician · +1 (415) ••• 9911' },
  ],
};

Object.assign(window, { HU_PHOTOS, HU_TRIPS, HU_DAYS, HU_ITEMS, HU_FLIGHT, HU_VAULT });
