// SF-Symbol-style monoline icons. Stroke 1.75, 24×24 viewbox unless noted.
// Each accepts `c` (color), `s` (size). Filled variants pass `fill=true`.

const HuIco = ({ children, s = 24, c = 'currentColor', sw = 1.75, fill = false, vb = '0 0 24 24' }) => (
  <svg width={s} height={s} viewBox={vb} fill={fill ? c : 'none'}
       stroke={fill ? 'none' : c} strokeWidth={sw}
       strokeLinecap="round" strokeLinejoin="round">{children}</svg>
);

const Ico = {
  // Type icons (used in item rows / tinted chips)
  flight: (p) => <HuIco {...p}><path d="M12 2l2.5 9 7 3.5-7 1.5L12 22l-2.5-6L2.5 14.5 9.5 11 12 2z"/></HuIco>,
  hotel:  (p) => <HuIco {...p}><path d="M3 21V8l9-5 9 5v13"/><path d="M3 21h18"/><path d="M9 21v-6h6v6"/><path d="M9 11h.01M15 11h.01M12 11h.01"/></HuIco>,
  restaurant: (p) => <HuIco {...p}><path d="M6 2v8a3 3 0 003 3v9"/><path d="M9 2v8"/><path d="M18 2c-2 0-3 2-3 5s1 5 3 5v9"/></HuIco>,
  activity: (p) => <HuIco {...p}><circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3a14 14 0 010 18M12 3a14 14 0 000 18"/></HuIco>,
  car:    (p) => <HuIco {...p}><path d="M5 11l1.5-4.5A2 2 0 018.4 5h7.2a2 2 0 011.9 1.5L19 11"/><path d="M3 17v-4a2 2 0 012-2h14a2 2 0 012 2v4"/><path d="M3 17h18"/><circle cx="7" cy="17" r="1.5"/><circle cx="17" cy="17" r="1.5"/></HuIco>,
  transport: (p) => <HuIco {...p}><rect x="5" y="3" width="14" height="15" rx="2"/><path d="M5 13h14M9 18l-1.5 3M15 18l1.5 3"/><circle cx="9" cy="15.5" r=".8" fill="currentColor"/><circle cx="15" cy="15.5" r=".8" fill="currentColor"/></HuIco>,
  cruise: (p) => <HuIco {...p}><path d="M3 17h18l-2 4H5l-2-4z"/><path d="M5 17V9l7-3 7 3v8"/><path d="M12 6V3"/></HuIco>,
  note:   (p) => <HuIco {...p}><path d="M5 3h11l3 3v15H5z"/><path d="M9 8h6M9 12h6M9 16h4"/></HuIco>,
  place:  (p) => <HuIco {...p}><path d="M12 21s7-7 7-12a7 7 0 10-14 0c0 5 7 12 7 12z"/><circle cx="12" cy="9" r="2.5"/></HuIco>,
  journal:(p) => <HuIco {...p}><path d="M5 4h13a1 1 0 011 1v15a1 1 0 01-1 1H5z"/><path d="M5 4v17"/><path d="M9 9h6M9 13h6M9 17h4"/></HuIco>,
  event:  (p) => <HuIco {...p}><rect x="3" y="5" width="18" height="16" rx="2"/><path d="M3 10h18M8 3v4M16 3v4"/></HuIco>,
  checklist:(p)=> <HuIco {...p}><path d="M5 6l2 2 4-4"/><path d="M5 14l2 2 4-4"/><path d="M14 7h6M14 15h6"/></HuIco>,

  // Tab bar
  trips:  (p) => <HuIco {...p}><path d="M12 2l2.5 9 7 3.5-7 1.5L12 22l-2.5-6L2.5 14.5 9.5 11 12 2z"/></HuIco>,
  tripsFill: (p) => <HuIco {...p} fill={true}><path d="M12 2l2.5 9 7 3.5-7 1.5L12 22l-2.5-6L2.5 14.5 9.5 11 12 2z"/></HuIco>,
  gallery:(p) => <HuIco {...p}><rect x="3" y="5" width="18" height="14" rx="2"/><circle cx="9" cy="11" r="1.8"/><path d="M3 17l5-4 4 3 3-2 6 5"/></HuIco>,
  galleryFill: (p) => <HuIco {...p} fill={true}><rect x="3" y="5" width="18" height="14" rx="2"/></HuIco>,
  vault:  (p) => <HuIco {...p}><rect x="4" y="11" width="16" height="10" rx="2"/><path d="M8 11V7a4 4 0 018 0v4"/></HuIco>,
  vaultFill: (p) => <HuIco {...p} fill={true}><rect x="4" y="11" width="16" height="10" rx="2"/><path d="M8 11V7a4 4 0 018 0v4" stroke={p?.c || 'currentColor'} strokeWidth="1.75" fill="none" strokeLinecap="round"/></HuIco>,
  settings:(p)=> <HuIco {...p}><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.7 1.7 0 00.3 1.8l.1.1a2 2 0 11-2.8 2.8l-.1-.1a1.7 1.7 0 00-1.8-.3 1.7 1.7 0 00-1 1.5V21a2 2 0 11-4 0v-.1a1.7 1.7 0 00-1-1.5 1.7 1.7 0 00-1.8.3l-.1.1a2 2 0 11-2.8-2.8l.1-.1a1.7 1.7 0 00.3-1.8 1.7 1.7 0 00-1.5-1H3a2 2 0 110-4h.1a1.7 1.7 0 001.5-1 1.7 1.7 0 00-.3-1.8l-.1-.1a2 2 0 112.8-2.8l.1.1a1.7 1.7 0 001.8.3H9a1.7 1.7 0 001-1.5V3a2 2 0 114 0v.1a1.7 1.7 0 001 1.5 1.7 1.7 0 001.8-.3l.1-.1a2 2 0 112.8 2.8l-.1.1a1.7 1.7 0 00-.3 1.8V9a1.7 1.7 0 001.5 1H21a2 2 0 110 4h-.1a1.7 1.7 0 00-1.5 1z"/></HuIco>,
  settingsFill: (p) => <HuIco {...p} fill={true}><path d="M19.4 15a1.7 1.7 0 00.3 1.8l.1.1a2 2 0 11-2.8 2.8l-.1-.1a1.7 1.7 0 00-1.8-.3 1.7 1.7 0 00-1 1.5V21a2 2 0 11-4 0v-.1a1.7 1.7 0 00-1-1.5 1.7 1.7 0 00-1.8.3l-.1.1a2 2 0 11-2.8-2.8l.1-.1a1.7 1.7 0 00.3-1.8 1.7 1.7 0 00-1.5-1H3a2 2 0 110-4h.1a1.7 1.7 0 001.5-1 1.7 1.7 0 00-.3-1.8l-.1-.1a2 2 0 112.8-2.8l.1.1a1.7 1.7 0 001.8.3H9a1.7 1.7 0 001-1.5V3a2 2 0 114 0v.1a1.7 1.7 0 001 1.5 1.7 1.7 0 001.8-.3l.1-.1a2 2 0 112.8 2.8l-.1.1a1.7 1.7 0 00-.3 1.8V9a1.7 1.7 0 001.5 1H21a2 2 0 110 4h-.1a1.7 1.7 0 00-1.5 1z"/><circle cx="12" cy="12" r="3" fill="#fff"/></HuIco>,

  // Nav
  back:   (p) => <HuIco {...p}><path d="M14 6l-6 6 6 6"/></HuIco>,
  plus:   (p) => <HuIco {...p}><path d="M12 5v14M5 12h14"/></HuIco>,
  share:  (p) => <HuIco {...p}><path d="M12 3v13M7 8l5-5 5 5"/><path d="M5 14v5a2 2 0 002 2h10a2 2 0 002-2v-5"/></HuIco>,
  edit:   (p) => <HuIco {...p}><path d="M14 4l6 6L9 21H3v-6L14 4z"/></HuIco>,
  inbox:  (p) => <HuIco {...p}><path d="M12 3v12m0 0l-4-4m4 4l4-4"/><path d="M3 15v3a2 2 0 002 2h14a2 2 0 002-2v-3"/></HuIco>,
  user:   (p) => <HuIco {...p}><circle cx="12" cy="9" r="4"/><path d="M3 21c1-4 4.5-6 9-6s8 2 9 6"/></HuIco>,
  addUser:(p) => <HuIco {...p}><circle cx="10" cy="9" r="4"/><path d="M2 21c1-3.5 4-5.5 8-5.5"/><path d="M18 13v6M15 16h6"/></HuIco>,
  more:   (p) => <HuIco {...p}><circle cx="5" cy="12" r="1.4" fill="currentColor"/><circle cx="12" cy="12" r="1.4" fill="currentColor"/><circle cx="19" cy="12" r="1.4" fill="currentColor"/></HuIco>,
  check:  (p) => <HuIco {...p}><path d="M4 12l5 5L20 6"/></HuIco>,
  chevron:(p) => <HuIco {...p}><path d="M9 6l6 6-6 6"/></HuIco>,
  chevronDown: (p) => <HuIco {...p}><path d="M6 9l6 6 6-6"/></HuIco>,
  close:  (p) => <HuIco {...p}><path d="M6 6l12 12M18 6L6 18"/></HuIco>,
  sparkle:(p) => <HuIco {...p}><path d="M12 3l1.6 5.4L19 10l-5.4 1.6L12 17l-1.6-5.4L5 10l5.4-1.6L12 3z"/></HuIco>,
  sparkleFill:(p)=> <HuIco {...p} fill={true}><path d="M12 3l1.6 5.4L19 10l-5.4 1.6L12 17l-1.6-5.4L5 10l5.4-1.6L12 3z"/></HuIco>,
  clock:  (p) => <HuIco {...p}><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></HuIco>,
  map:    (p) => <HuIco {...p}><path d="M9 4L3 6v14l6-2 6 2 6-2V4l-6 2-6-2z"/><path d="M9 4v14M15 6v14"/></HuIco>,

  // Vault
  shield: (p) => <HuIco {...p}><path d="M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6l8-3z"/><path d="M9 12l2 2 4-4"/></HuIco>,
  globe:  (p) => <HuIco {...p}><circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3a14 14 0 010 18M12 3a14 14 0 000 18"/></HuIco>,
  passport:(p)=> <HuIco {...p}><rect x="5" y="3" width="14" height="18" rx="2"/><circle cx="12" cy="11" r="3"/><path d="M9 17h6"/></HuIco>,
  faceid: (p) => <HuIco {...p}><path d="M3 7V5a2 2 0 012-2h2M3 17v2a2 2 0 002 2h2M17 3h2a2 2 0 012 2v2M17 21h2a2 2 0 002-2v-2"/><path d="M9 9v2M15 9v2M12 9v4l-1 1M9 15c1 1 2 1.5 3 1.5s2-.5 3-1.5"/></HuIco>,
  lock:   (p) => <HuIco {...p}><rect x="4" y="11" width="16" height="10" rx="2"/><path d="M8 11V7a4 4 0 018 0v4"/></HuIco>,

  // Misc
  arrowRight: (p) => <HuIco {...p}><path d="M5 12h14m-6-6l6 6-6 6"/></HuIco>,
  airplane: (p) => <HuIco {...p}><path d="M21 11l-9 9-2-1 3-6-5-1L4 16 2 15l5-7-2-3 1-2 4 4 7-4 2 1-4 7 6 0z"/></HuIco>,
  sun:    (p) => <HuIco {...p}><circle cx="12" cy="12" r="4"/><path d="M12 3v2M12 19v2M3 12h2M19 12h2M5.6 5.6l1.4 1.4M17 17l1.4 1.4M5.6 18.4l1.4-1.4M17 7l1.4-1.4"/></HuIco>,
  moon:   (p) => <HuIco {...p}><path d="M20 14A8 8 0 0110 4a8 8 0 1010 10z"/></HuIco>,
};

window.Ico = Ico;
window.HuIco = HuIco;
