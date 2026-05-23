// Trip Detail / Day view + day pill scroller + item rows.

// ──────────────────────────────────────────────────────────────────────────
// Day pill — small card with weekday + day#, optional dot for items.
// ──────────────────────────────────────────────────────────────────────────
function HuDayPill({ day, active, pal, onClick }) {
  return (
    <button onClick={onClick} style={{
      flexShrink: 0, width: 58, height: 74, borderRadius: 16,
      background: active ? pal.accent : pal.surface,
      color: active ? pal.onAccent : pal.ink,
      border: 'none', cursor: 'pointer',
      display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center',
      gap: 1, transition: 'all 0.15s',
      boxShadow: active
        ? '0 6px 16px rgba(0,0,0,0.12)'
        : '0 1px 2px rgba(0,0,0,0.04), 0 0 0 0.5px rgba(0,0,0,0.04)',
      transform: active ? 'translateY(-2px)' : 'none',
    }}>
      <div style={{ fontSize: 10, fontWeight: 600, letterSpacing: '0.08em',
                    opacity: active ? 0.85 : 0.5, textTransform: 'uppercase' }}>
        {day.weekday}
      </div>
      <div style={{ fontSize: 22, fontWeight: 700, letterSpacing: -0.5,
                    fontVariantNumeric: 'tabular-nums', lineHeight: 1 }}>
        {day.day}
      </div>
      <div style={{ fontSize: 9.5, fontWeight: 600, letterSpacing: '0.08em',
                    opacity: active ? 0.7 : 0.4, textTransform: 'uppercase' }}>
        {day.month}
      </div>
      {day.count > 0 && (
        <div style={{
          marginTop: 2,
          width: 14, height: 4, borderRadius: 2,
          background: active ? 'rgba(255,255,255,0.55)' : pal.ink3,
          opacity: active ? 1 : 0.55,
        }} />
      )}
    </button>
  );
}

// ──────────────────────────────────────────────────────────────────────────
// Timeline item — left time rail + card content
// ──────────────────────────────────────────────────────────────────────────
function HuTimelineItem({ item, last, pal, onOpen }) {
  const tint = HU_TYPE_TINT[item.type] || HU_TYPE_TINT.note;
  return (
    <div style={{ display: 'flex', gap: 14, padding: '0 16px', position: 'relative' }}>
      {/* Time + rail column */}
      <div style={{ width: 56, paddingTop: 12, flexShrink: 0, position: 'relative' }}>
        {item.timeLabel ? (
          <div style={{ fontSize: 12, fontWeight: 600, color: pal.ink, lineHeight: 1.2 }}>
            <div style={{ fontVariantNumeric: 'tabular-nums' }}>
              {item.timeLabel.replace(/ (AM|PM)/, '')}
            </div>
            <div style={{ fontSize: 10, color: pal.ink3, letterSpacing: 0.05 }}>
              {item.timeLabel.includes('AM') ? 'AM' : item.timeLabel.includes('PM') ? 'PM' : ''}
            </div>
            {item.dur && (
              <div style={{ fontSize: 10, color: pal.ink3, marginTop: 6 }}>{item.dur}</div>
            )}
          </div>
        ) : (
          <div style={{ fontSize: 11, color: pal.ink3, paddingTop: 4, fontWeight: 500, letterSpacing: '0.08em' }}>
            ALL DAY
          </div>
        )}
        {/* Rail dot */}
        <div style={{
          position: 'absolute', right: -7, top: 18,
          width: 10, height: 10, borderRadius: 5,
          background: tint.fg, border: '2px solid ' + pal.bg, zIndex: 2,
        }} />
        {/* Rail line */}
        {!last && (
          <div style={{
            position: 'absolute', right: -3, top: 28, bottom: -16,
            width: 2, background: pal.divider, zIndex: 1,
          }} />
        )}
      </div>

      {/* Item card */}
      <div onClick={onOpen} style={{
        flex: 1, minWidth: 0, marginBottom: 12, cursor: 'pointer',
        background: pal.surface, borderRadius: 16, padding: 12,
        boxShadow: '0 1px 2px rgba(0,0,0,0.03), 0 0 0 0.5px rgba(0,0,0,0.04)',
        display: 'flex', gap: 12,
      }}>
        <HuTypeChip type={item.type} size={36} radius={11} />
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{ fontSize: 16, fontWeight: 600, color: pal.ink, letterSpacing: -0.2, lineHeight: 1.25 }}>
            {item.title}
          </div>
          {item.sub && (
            <div style={{ fontSize: 13, color: tint.fg, fontWeight: 500, marginTop: 2 }}>
              {item.sub}
            </div>
          )}
          {item.where && (
            <div style={{ fontSize: 13, color: pal.ink2, marginTop: 3 }}>
              {item.where}
            </div>
          )}
          {item.summary && (
            <div style={{ fontSize: 13, color: pal.ink2, marginTop: 6, lineHeight: 1.4,
                          textWrap: 'pretty' }}>
              {item.summary}
            </div>
          )}
        </div>
      </div>
    </div>
  );
}

// ──────────────────────────────────────────────────────────────────────────
// Stack item — same content but no time rail, time as pill at top
// ──────────────────────────────────────────────────────────────────────────
function HuStackItem({ item, pal, onOpen }) {
  const tint = HU_TYPE_TINT[item.type] || HU_TYPE_TINT.note;
  return (
    <div onClick={onOpen} style={{
      margin: '0 16px 10px', borderRadius: 18, padding: '12px 14px',
      background: pal.surface, cursor: 'pointer',
      boxShadow: '0 1px 2px rgba(0,0,0,0.03), 0 0 0 0.5px rgba(0,0,0,0.04)',
      borderLeft: `3px solid ${tint.fg}`,
    }}>
      <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginBottom: 8 }}>
        <HuTypeChip type={item.type} size={32} radius={10} />
        <div style={{ fontSize: 11, fontWeight: 700, color: tint.fg, letterSpacing: '0.1em' }}>
          {item.type.toUpperCase()}
        </div>
        <div style={{ flex: 1 }} />
        {item.timeLabel && (
          <div style={{ fontSize: 12, fontWeight: 600, color: pal.ink, fontVariantNumeric: 'tabular-nums' }}>
            {item.timeLabel}
          </div>
        )}
      </div>
      <div style={{ fontSize: 17, fontWeight: 600, color: pal.ink, letterSpacing: -0.3 }}>
        {item.title}
      </div>
      {item.where && (
        <div style={{ fontSize: 13, color: pal.ink2, marginTop: 3 }}>{item.where}</div>
      )}
      {item.summary && (
        <div style={{ fontSize: 13, color: pal.ink2, marginTop: 6, lineHeight: 1.4 }}>
          {item.summary}
        </div>
      )}
    </div>
  );
}

// Group items by part-of-day
function groupByPartOfDay(items) {
  const buckets = { Morning: [], Afternoon: [], Evening: [], 'All day': [] };
  items.forEach(it => {
    if (!it.time) return buckets['All day'].push(it);
    const h = parseInt(it.time.split(':')[0], 10);
    if (h < 12) buckets.Morning.push(it);
    else if (h < 17) buckets.Afternoon.push(it);
    else buckets.Evening.push(it);
  });
  return buckets;
}

// ──────────────────────────────────────────────────────────────────────────
// Trip Detail screen
// ──────────────────────────────────────────────────────────────────────────
function TripDetail({ trip, pal, onBack, onOpenItem, layout = 'timeline' }) {
  const [activeDay, setActiveDay] = React.useState(2);
  const items = HU_ITEMS[activeDay] || [];
  const dayScrollRef = React.useRef(null);

  // Auto-scroll active pill into view
  React.useEffect(() => {
    const el = dayScrollRef.current?.querySelector(`[data-day="${activeDay}"]`);
    if (el && el.scrollIntoView) {
      el.parentElement.scrollTo({ left: el.offsetLeft - 30, behavior: 'smooth' });
    }
  }, [activeDay]);

  return (
    <div style={{ position: 'absolute', inset: 0, background: pal.bg, overflow: 'hidden' }}>
      {/* Hero strip — compact, collapsed-ish trip cover */}
      <HuPhoto src={trip.photo} alt={trip.name} fallbackHue={20}
               style={{ position: 'absolute', top: 0, left: 0, right: 0, height: 240 }}
               overlay="linear-gradient(180deg, rgba(0,0,0,0.42) 0%, rgba(0,0,0,0) 30%, rgba(0,0,0,0) 50%, rgba(0,0,0,0.6) 100%)">
        {/* Top nav row */}
        <div style={{
          position: 'absolute', top: 54, left: 14, right: 14,
          display: 'flex', alignItems: 'center', justifyContent: 'space-between',
        }}>
          <HuIconButton icon={Ico.back} pal={pal} dark onClick={onBack} />
          <div style={{ display: 'flex', gap: 8 }}>
            <HuIconButton icon={Ico.addUser} pal={pal} dark />
            <HuIconButton icon={Ico.share} pal={pal} dark />
            <HuIconButton icon={Ico.more} pal={pal} dark />
          </div>
        </div>

        {/* Title overlay — sits above the rising content panel */}
        <div style={{ position: 'absolute', left: 18, right: 18, bottom: 56, color: '#fff' }}>
          <div style={{ fontSize: 11, fontWeight: 600, letterSpacing: '0.1em', opacity: 0.85, textTransform: 'uppercase' }}>
            {trip.location || trip.range}
          </div>
          <div style={{ fontSize: 28, fontWeight: 700, letterSpacing: -0.5, marginTop: 2,
                        display: 'flex', alignItems: 'center', gap: 8 }}>
            <span style={{ fontSize: 22 }}>{trip.emoji}</span>
            <span>{trip.name}</span>
          </div>
          <div style={{ fontSize: 13, opacity: 0.85, marginTop: 1, fontWeight: 500 }}>
            {trip.range} · {trip.days} days
          </div>
        </div>
      </HuPhoto>

      {/* Content panel (rounded top, slides under photo a bit) */}
      <div style={{
        position: 'absolute', top: 224, left: 0, right: 0, bottom: 0,
        background: pal.bg, borderTopLeftRadius: 24, borderTopRightRadius: 24,
        boxShadow: '0 -8px 24px rgba(0,0,0,0.06)',
        display: 'flex', flexDirection: 'column', overflow: 'hidden',
      }}>
        {/* Day pill scroller */}
        <div style={{ paddingTop: 14, paddingBottom: 6 }}>
          <div ref={dayScrollRef}
               style={{ display: 'flex', gap: 8, padding: '4px 16px 8px',
                        overflowX: 'auto', overflowY: 'hidden' }}
               className="hu-scroll-x">
            {HU_DAYS.map(d => (
              <div key={d.idx} data-day={d.idx}>
                <HuDayPill day={d} active={d.idx === activeDay} pal={pal}
                           onClick={() => setActiveDay(d.idx)} />
              </div>
            ))}
          </div>
          {/* Day header line */}
          <div style={{ padding: '4px 18px 6px', display: 'flex', alignItems: 'baseline', justifyContent: 'space-between' }}>
            <div style={{ fontSize: 17, fontWeight: 600, color: pal.ink, letterSpacing: -0.3 }}>
              Day {activeDay} · {HU_DAYS[activeDay-1].weekday}, {HU_DAYS[activeDay-1].month} {HU_DAYS[activeDay-1].day}
            </div>
            <div style={{ fontSize: 12, color: pal.ink3, fontWeight: 500 }}>
              {items.length} {items.length === 1 ? 'plan' : 'plans'}
            </div>
          </div>
        </div>

        {/* Items */}
        <div style={{ flex: 1, overflowY: 'auto', paddingTop: 8, paddingBottom: 130 }} className="hu-scroll">
          {layout === 'timeline' && items.map((it, i) =>
            <HuTimelineItem key={it.id} item={it} last={i === items.length - 1}
                            pal={pal} onOpen={() => onOpenItem(it)} />
          )}
          {layout === 'stack' && items.map(it =>
            <HuStackItem key={it.id} item={it} pal={pal} onOpen={() => onOpenItem(it)} />
          )}
          {layout === 'grouped' && (() => {
            const groups = groupByPartOfDay(items);
            return Object.entries(groups).filter(([_, list]) => list.length > 0).map(([label, list]) => (
              <div key={label}>
                <div style={{ padding: '12px 22px 6px', fontSize: 11, fontWeight: 700,
                              letterSpacing: '0.12em', color: pal.ink3, textTransform: 'uppercase' }}>
                  {label}
                </div>
                {list.map(it =>
                  <HuStackItem key={it.id} item={it} pal={pal} onOpen={() => onOpenItem(it)} />
                )}
              </div>
            ));
          })()}
        </div>
      </div>

      {/* Floating add button */}
      <button style={{
        position: 'absolute', right: 20, bottom: 110, zIndex: 20,
        width: 52, height: 52, borderRadius: 26, border: 'none',
        background: pal.accent, color: pal.onAccent,
        boxShadow: '0 8px 20px rgba(0,0,0,0.18), 0 0 0 0.5px rgba(0,0,0,0.06)',
        display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer',
      }}>
        <Ico.plus s={22} c={pal.onAccent} sw={2.2} />
      </button>
    </div>
  );
}

window.TripDetail = TripDetail;
window.HuDayPill = HuDayPill;
window.HuTimelineItem = HuTimelineItem;
window.HuStackItem = HuStackItem;
