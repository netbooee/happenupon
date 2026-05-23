// Trips list screen (with hero tiles) + Trip Detail / Day view.

// ──────────────────────────────────────────────────────────────────────────
// Featured "Now" hero card — big, cinematic. Full-bleed photo + meta strip.
// ──────────────────────────────────────────────────────────────────────────
function HuNowHero({ trip, pal, onOpen }) {
  return (
    <div onClick={onOpen} style={{
      margin: '0 16px', borderRadius: 26, overflow: 'hidden',
      background: pal.surface, cursor: 'pointer',
      boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 12px 30px rgba(0,0,0,0.08), 0 0 0 0.5px rgba(0,0,0,0.04)',
    }}>
      {/* Hero photo */}
      <HuPhoto src={trip.photo} alt={trip.name} fallbackHue={20}
               style={{ height: 270, width: '100%' }}
               overlay="linear-gradient(180deg, rgba(0,0,0,0.32) 0%, rgba(0,0,0,0) 25%, rgba(0,0,0,0) 55%, rgba(0,0,0,0.72) 100%)">
        {/* Top-left live pill */}
        <div style={{
          position: 'absolute', top: 16, left: 16,
          display: 'flex', alignItems: 'center', gap: 6,
          padding: '6px 10px 6px 8px', borderRadius: 999,
          background: 'rgba(255,255,255,0.18)',
          backdropFilter: 'blur(20px) saturate(160%)',
          WebkitBackdropFilter: 'blur(20px) saturate(160%)',
          border: '0.5px solid rgba(255,255,255,0.3)',
          color: '#fff', fontSize: 11, fontWeight: 600, letterSpacing: '0.1em',
        }}>
          <span style={{ width: 6, height: 6, borderRadius: 3, background: '#43d471', boxShadow: '0 0 8px #43d471' }} />
          TODAY · DAY {trip.currentDay} OF {trip.days}
        </div>

        {/* Top-right counts pill */}
        <div style={{
          position: 'absolute', top: 16, right: 16,
          display: 'flex', alignItems: 'center', gap: 8,
          padding: '7px 12px', borderRadius: 999,
          background: 'rgba(0,0,0,0.32)',
          backdropFilter: 'blur(20px)',
          color: '#fff', fontSize: 12, fontWeight: 500,
        }}>
          <span>📍 {trip.location}</span>
        </div>

        {/* Bottom title block */}
        <div style={{ position: 'absolute', left: 18, right: 18, bottom: 18, color: '#fff' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
            <span style={{ fontSize: 22 }}>{trip.emoji}</span>
            <div style={{ fontSize: 30, fontWeight: 700, letterSpacing: -0.6, lineHeight: 1.05 }}>
              {trip.name}
            </div>
          </div>
          <div style={{ marginTop: 4, fontSize: 14, opacity: 0.88, fontWeight: 500 }}>
            {trip.range}
          </div>
        </div>
      </HuPhoto>

      {/* Item count strip */}
      <div style={{ display: 'flex', justifyContent: 'space-around', padding: '14px 8px',
                    borderTop: '0.5px solid ' + pal.divider }}>
        {[
          ['flight', trip.counts.flight, 'flights'],
          ['hotel', trip.counts.hotel, 'stays'],
          ['restaurant', trip.counts.restaurant, 'dining'],
          ['activity', trip.counts.activity, 'plans'],
        ].map(([k, n, label]) => {
          const t = HU_TYPE_TINT[k]; const I = Ico[k];
          return (
            <div key={k} style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 4 }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
                <I s={14} c={t.fg} sw={2} />
                <span style={{ fontSize: 15, fontWeight: 600, color: pal.ink, fontVariantNumeric: 'tabular-nums' }}>{n}</span>
              </div>
              <span style={{ fontSize: 10.5, fontWeight: 500, color: pal.ink3, letterSpacing: '0.04em' }}>{label}</span>
            </div>
          );
        })}
      </div>
    </div>
  );
}

// ──────────────────────────────────────────────────────────────────────────
// Upcoming hero card — medium height photo + title row + count strip.
// ──────────────────────────────────────────────────────────────────────────
function HuUpcomingCard({ trip, pal, onOpen }) {
  return (
    <div onClick={onOpen} style={{
      margin: '0 16px 12px', borderRadius: 22, overflow: 'hidden',
      background: pal.surface, cursor: 'pointer',
      boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 6px 18px rgba(0,0,0,0.04), 0 0 0 0.5px rgba(0,0,0,0.04)',
    }}>
      <HuPhoto src={trip.photo} alt={trip.name} fallbackHue={trip.id === 'mallorca' ? 230 : 200}
               style={{ height: 175, width: '100%' }}
               overlay="linear-gradient(180deg, rgba(0,0,0,0) 30%, rgba(0,0,0,0.55) 100%)">
        {/* Countdown */}
        <div style={{
          position: 'absolute', top: 12, left: 12,
          padding: '5px 10px', borderRadius: 999,
          background: 'rgba(255,255,255,0.92)',
          color: pal.ink, fontSize: 11, fontWeight: 600, letterSpacing: '0.04em',
        }}>
          {trip.daysAway === 1 ? 'Tomorrow' : `in ${trip.daysAway} days`}
        </div>
        {trip.sample && (
          <div style={{
            position: 'absolute', top: 12, right: 12,
            padding: '5px 9px', borderRadius: 6,
            background: 'rgba(255,255,255,0.92)',
            color: '#A86619', fontSize: 10, fontWeight: 700, letterSpacing: '0.12em',
          }}>SAMPLE</div>
        )}
        <div style={{ position: 'absolute', left: 14, right: 14, bottom: 12, color: '#fff' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 7 }}>
            <span style={{ fontSize: 17 }}>{trip.emoji}</span>
            <div style={{ fontSize: 22, fontWeight: 700, letterSpacing: -0.4 }}>{trip.name}</div>
          </div>
          <div style={{ fontSize: 13, opacity: 0.9, fontWeight: 500, marginTop: 1 }}>{trip.range}</div>
        </div>
      </HuPhoto>
      <div style={{
        display: 'flex', alignItems: 'center', gap: 14, padding: '10px 14px',
        fontSize: 13, color: pal.ink2, fontWeight: 500,
      }}>
        {[
          ['flight', trip.counts.flight],
          ['hotel', trip.counts.hotel],
          ['restaurant', trip.counts.restaurant],
          ['activity', trip.counts.activity],
        ].map(([k, n]) => {
          const I = Ico[k]; const t = HU_TYPE_TINT[k];
          return (
            <div key={k} style={{ display: 'flex', alignItems: 'center', gap: 5 }}>
              <I s={14} c={t.fg} sw={2} />
              <span style={{ fontVariantNumeric: 'tabular-nums', color: pal.ink }}>{n}</span>
            </div>
          );
        })}
        <div style={{ flex: 1 }} />
        <Ico.chevron s={14} c={pal.ink3} sw={2.5} />
      </div>
    </div>
  );
}

// ──────────────────────────────────────────────────────────────────────────
// Past row — compressed (small thumb + meta + chevron)
// ──────────────────────────────────────────────────────────────────────────
function HuPastRow({ trip, pal, last, onOpen }) {
  return (
    <div onClick={onOpen} style={{
      display: 'flex', alignItems: 'center', gap: 12, padding: '10px 14px',
      borderBottom: last ? 'none' : '0.5px solid ' + pal.divider,
      cursor: 'pointer',
    }}>
      <HuPhoto src={trip.photo} alt={trip.name} fallbackHue={40}
               style={{ width: 56, height: 56, borderRadius: 12, flexShrink: 0 }} />
      <div style={{ flex: 1, minWidth: 0 }}>
        <div style={{ fontSize: 16, fontWeight: 600, color: pal.ink, letterSpacing: -0.2 }}>
          <span style={{ marginRight: 6 }}>{trip.emoji}</span>{trip.name}
        </div>
        <div style={{ fontSize: 13, color: pal.ink3, marginTop: 1 }}>
          {trip.range} · {trip.days} days
        </div>
      </div>
      <Ico.chevron s={14} c={pal.ink3} sw={2.5} />
    </div>
  );
}

// ──────────────────────────────────────────────────────────────────────────
// Trips List screen
// ──────────────────────────────────────────────────────────────────────────
function TripsScreen({ pal, openTrip, openPaywall, density }) {
  const now      = HU_TRIPS.filter(t => t.bucket === 'now');
  const upcoming = HU_TRIPS.filter(t => t.bucket === 'upcoming');
  const past     = HU_TRIPS.filter(t => t.bucket === 'past');

  return (
    <HuScroll pal={pal}>
      <HuNavTop title="Trips" pal={pal}
        trailing={<>
          <HuIconButton icon={Ico.inbox} pal={pal} />
          <HuIconButton icon={Ico.plus} pal={pal} />
        </>}
      />

      {/* Pro nudge */}
      <div onClick={openPaywall} style={{
        margin: '0 16px 8px', padding: '12px 14px', borderRadius: 16,
        background: pal.accentSoft,
        display: 'flex', alignItems: 'center', gap: 12, cursor: 'pointer',
      }}>
        <div style={{
          width: 34, height: 34, borderRadius: 10, background: pal.accent,
          display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0,
        }}>
          <Ico.sparkleFill s={18} c="#fff" />
        </div>
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{ fontSize: 14, fontWeight: 600, color: pal.ink, letterSpacing: -0.1 }}>
            Unlock unlimited trips
          </div>
          <div style={{ fontSize: 12, color: pal.ink2, marginTop: 1 }}>
            2 of 2 free trips used · email auto-parse & more
          </div>
        </div>
        <Ico.chevron s={14} c={pal.accent} sw={2.5} />
      </div>

      {/* NOW */}
      {now.length > 0 && (
        <>
          <HuEyebrow pal={pal}>Now</HuEyebrow>
          {now.map(t => <HuNowHero key={t.id} trip={t} pal={pal} onOpen={() => openTrip(t.id)} />)}
        </>
      )}

      {/* UPCOMING */}
      <HuEyebrow pal={pal} action="See all">Upcoming · {upcoming.length}</HuEyebrow>
      {upcoming.map(t => <HuUpcomingCard key={t.id} trip={t} pal={pal} onOpen={() => openTrip(t.id)} />)}

      {/* PAST */}
      <HuEyebrow pal={pal}>Past · {past.length}</HuEyebrow>
      <HuCard pal={pal}>
        {past.map((t, i) => (
          <HuPastRow key={t.id} trip={t} pal={pal}
                     last={i === past.length - 1}
                     onOpen={() => openTrip(t.id)} />
        ))}
      </HuCard>

      <div style={{ height: 40 }} />
    </HuScroll>
  );
}

window.TripsScreen = TripsScreen;
