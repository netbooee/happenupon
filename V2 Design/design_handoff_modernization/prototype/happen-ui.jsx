// Theme tokens + small UI primitives shared across screens.

// ─── PALETTES ──────────────────────────────────────────────────────────────
const HU_PALETTES = {
  dusk: {
    name: 'Dusk',
    bg: '#F5F1EA',           // warm chrome background
    surface: '#FFFFFF',
    surfaceAlt: '#FAF7F2',
    ink: '#1A1816',
    ink2: '#5C544A',
    ink3: '#9E978C',
    divider: 'rgba(26, 24, 22, 0.07)',
    accent: '#C5573D',       // dusk coral
    accentSoft: '#FBE9E3',
    onAccent: '#FFFFFF',
    statusDark: false,
  },
  tide: {
    name: 'Tide',
    bg: '#EEF1F4',
    surface: '#FFFFFF',
    surfaceAlt: '#F6F8FB',
    ink: '#0E1726',
    ink2: '#475569',
    ink3: '#94A3B8',
    divider: 'rgba(15, 23, 42, 0.07)',
    accent: '#1F5FBF',
    accentSoft: '#E1ECFB',
    onAccent: '#FFFFFF',
    statusDark: false,
  },
  stock: {
    name: 'Classic',
    bg: '#F2F2F7',
    surface: '#FFFFFF',
    surfaceAlt: '#F8F8FB',
    ink: '#000000',
    ink2: '#3C3C43',
    ink3: 'rgba(60,60,67,0.6)',
    divider: 'rgba(60,60,67,0.18)',
    accent: '#007AFF',
    accentSoft: '#E1EFFE',
    onAccent: '#FFFFFF',
    statusDark: false,
  },
};

// Type tints — { bg, fg } pair for chip + icon
const HU_TYPE_TINT = {
  flight:    { bg: '#E3EEFB', fg: '#2A6FBF' },
  hotel:     { bg: '#F8E1E8', fg: '#B73864' },
  restaurant:{ bg: '#FBEAD2', fg: '#A86619' },
  activity:  { bg: '#E9E0F5', fg: '#6A45A8' },
  car:       { bg: '#DEEFE2', fg: '#2E7D4A' },
  transport: { bg: '#DDEEEE', fg: '#1F7878' },
  cruise:    { bg: '#DBE9F4', fg: '#345D8B' },
  note:      { bg: '#EFECE6', fg: '#5C544A' },
  place:     { bg: '#F8DEDA', fg: '#B0432F' },
  journal:   { bg: '#F2E9D8', fg: '#7A6238' },
  event:     { bg: '#E5E7F5', fg: '#3F4DA8' },
  checklist: { bg: '#E1F0E6', fg: '#357A4F' },
};

// ─── DEVICE FRAME WRAPPER ──────────────────────────────────────────────────
function HuFrame({ children, dark = false, time = '10:24' }) {
  return (
    <div style={{
      width: 402, height: 874, borderRadius: 54, overflow: 'hidden',
      position: 'relative', background: dark ? '#000' : '#F2F2F7',
      boxShadow: '0 40px 80px rgba(0,0,0,0.18), 0 0 0 1px rgba(0,0,0,0.12)',
      fontFamily: '-apple-system, "SF Pro Text", system-ui, sans-serif',
      WebkitFontSmoothing: 'antialiased',
    }}>
      <div style={{
        position: 'absolute', top: 11, left: '50%', transform: 'translateX(-50%)',
        width: 126, height: 37, borderRadius: 24, background: '#000', zIndex: 50,
      }} />
      <div style={{ position: 'absolute', top: 0, left: 0, right: 0, zIndex: 40 }}>
        <IOSStatusBar dark={dark} time={time} />
      </div>
      <div style={{ height: '100%', position: 'relative' }}>{children}</div>
    </div>
  );
}

// ─── SF-style large nav title with optional inline pills ─────────────────
function HuNavTop({ title, pal, leading, trailing, pad = '54px 18px 14px' }) {
  return (
    <div style={{ padding: pad, display: 'flex', alignItems: 'flex-end', justifyContent: 'space-between' }}>
      <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
        {leading}
        <div style={{ fontSize: 34, fontWeight: 700, letterSpacing: -0.7, color: pal.ink, lineHeight: 1.05 }}>{title}</div>
      </div>
      <div style={{ display: 'flex', gap: 8 }}>{trailing}</div>
    </div>
  );
}

// ─── Round icon button (white circle, used in nav corners) ───────────────
function HuIconButton({ icon, onClick, size = 38, pal, dark = false, badge }) {
  const Icon = icon;
  return (
    <button onClick={onClick} style={{
      width: size, height: size, borderRadius: size/2,
      background: dark ? 'rgba(255,255,255,0.18)' : pal.surface,
      border: 'none', display: 'flex', alignItems: 'center', justifyContent: 'center',
      boxShadow: dark ? 'none' : '0 1px 2px rgba(0,0,0,0.06), 0 0 0 0.5px rgba(0,0,0,0.04)',
      cursor: 'pointer', position: 'relative',
      backdropFilter: dark ? 'blur(20px)' : 'none', WebkitBackdropFilter: dark ? 'blur(20px)' : 'none',
    }}>
      <Icon s={20} c={dark ? '#fff' : pal.ink} />
      {badge && <span style={{
        position: 'absolute', top: 3, right: 3, width: 8, height: 8, borderRadius: 4,
        background: pal.accent, border: '1.5px solid ' + (dark ? '#000' : pal.surface),
      }} />}
    </button>
  );
}

// ─── Eyebrow / section header (caps tracked) ─────────────────────────────
function HuEyebrow({ children, pal, action }) {
  return (
    <div style={{ display: 'flex', alignItems: 'baseline', justifyContent: 'space-between',
                  padding: '20px 22px 8px' }}>
      <div style={{
        fontSize: 11, fontWeight: 700, color: pal.ink3,
        letterSpacing: '0.12em', textTransform: 'uppercase',
      }}>{children}</div>
      {action && <div style={{ fontSize: 13, color: pal.accent, fontWeight: 500 }}>{action}</div>}
    </div>
  );
}

// ─── Tab bar (bottom) ─────────────────────────────────────────────────────
function HuTabBar({ active, onNav, pal }) {
  const tabs = [
    { id: 'trips',    label: 'Trips',    icon: Ico.trips,    iconFill: Ico.tripsFill },
    { id: 'gallery',  label: 'Gallery',  icon: Ico.gallery,  iconFill: Ico.galleryFill },
    { id: 'vault',    label: 'Vault',    icon: Ico.vault,    iconFill: Ico.vaultFill },
    { id: 'settings', label: 'Settings', icon: Ico.settings, iconFill: Ico.settingsFill },
  ];
  return (
    <div style={{
      position: 'absolute', left: 0, right: 0, bottom: 0, zIndex: 30,
      padding: '8px 14px 24px',
      background: 'linear-gradient(to top, ' + pal.bg + ' 60%, transparent)',
      pointerEvents: 'none',
    }}>
      <div style={{
        display: 'flex', alignItems: 'center', justifyContent: 'space-around',
        padding: '6px 4px', borderRadius: 26,
        background: 'rgba(255,255,255,0.78)',
        backdropFilter: 'blur(20px) saturate(180%)',
        WebkitBackdropFilter: 'blur(20px) saturate(180%)',
        boxShadow: '0 1px 0 rgba(255,255,255,0.6) inset, 0 8px 24px rgba(0,0,0,0.08), 0 0 0 0.5px rgba(0,0,0,0.04)',
        pointerEvents: 'auto',
      }}>
        {tabs.map(t => {
          const A = active === t.id;
          const I = A ? t.iconFill : t.icon;
          return (
            <button key={t.id} onClick={() => onNav(t.id)} style={{
              flex: 1, background: 'none', border: 'none', cursor: 'pointer',
              padding: '6px 0', display: 'flex', flexDirection: 'column',
              alignItems: 'center', gap: 2,
            }}>
              <I s={24} c={A ? pal.accent : pal.ink2} />
              <span style={{ fontSize: 10.5, fontWeight: A ? 600 : 500,
                             color: A ? pal.accent : pal.ink2, letterSpacing: 0.1 }}>
                {t.label}
              </span>
            </button>
          );
        })}
      </div>
    </div>
  );
}

// ─── Scrollable screen body ──────────────────────────────────────────────
function HuScroll({ children, pad = 0, pal }) {
  return (
    <div style={{
      position: 'absolute', inset: 0, paddingTop: pad, paddingBottom: 100,
      overflowY: 'auto', overflowX: 'hidden',
      WebkitOverflowScrolling: 'touch', background: pal.bg,
    }} className="hu-scroll">
      {children}
    </div>
  );
}

// ─── Tinted icon chip (item types) ───────────────────────────────────────
function HuTypeChip({ type, size = 38, radius = 12 }) {
  const t = HU_TYPE_TINT[type] || HU_TYPE_TINT.note;
  const I = Ico[type] || Ico.note;
  return (
    <div style={{
      width: size, height: size, borderRadius: radius, background: t.bg,
      display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0,
    }}>
      <I s={Math.round(size * 0.55)} c={t.fg} sw={1.85} />
    </div>
  );
}

// ─── Grouped inset list ──────────────────────────────────────────────────
function HuCard({ children, pal, style = {} }) {
  return (
    <div style={{
      background: pal.surface, borderRadius: 18, margin: '0 16px',
      boxShadow: '0 1px 2px rgba(0,0,0,0.03), 0 0 0 0.5px rgba(0,0,0,0.04)',
      overflow: 'hidden', ...style,
    }}>{children}</div>
  );
}

function HuRow({ children, divider = true, pad = '14px 16px', pal, onClick }) {
  return (
    <div onClick={onClick} style={{
      padding: pad, position: 'relative',
      borderBottom: divider ? '0.5px solid ' + pal.divider : 'none',
      display: 'flex', alignItems: 'center', gap: 12,
      cursor: onClick ? 'pointer' : 'default',
    }}>{children}</div>
  );
}

// ─── Photo placeholder (used while img loads or if blocked) ──────────────
function HuPhoto({ src, alt, style = {}, overlay, children, fallbackHue = 30 }) {
  return (
    <div style={{
      position: 'relative', overflow: 'hidden',
      background: `linear-gradient(135deg, oklch(0.55 0.12 ${fallbackHue}), oklch(0.35 0.08 ${fallbackHue + 30}))`,
      ...style,
    }}>
      <img src={src} alt={alt}
           style={{ width: '100%', height: '100%', objectFit: 'cover', display: 'block' }}
           onError={(e) => { e.target.style.display = 'none'; }} />
      {overlay && <div style={{
        position: 'absolute', inset: 0,
        background: overlay,
      }} />}
      {children}
    </div>
  );
}

Object.assign(window, {
  HU_PALETTES, HU_TYPE_TINT,
  HuFrame, HuNavTop, HuIconButton, HuEyebrow, HuTabBar, HuScroll,
  HuTypeChip, HuCard, HuRow, HuPhoto,
});
