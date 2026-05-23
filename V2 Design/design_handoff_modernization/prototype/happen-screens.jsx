// Item Detail (Edit Flight), Vault, Settings, Paywall sheet.

// ──────────────────────────────────────────────────────────────────────────
// Modal sheet wrapper — slides up from bottom, grabber on top.
// ──────────────────────────────────────────────────────────────────────────
function HuSheet({ open, onClose, children, pal, height = '92%' }) {
  return (
    <>
      {/* Scrim */}
      <div onClick={onClose} style={{
        position: 'absolute', inset: 0, background: 'rgba(0,0,0,0.35)',
        opacity: open ? 1 : 0, pointerEvents: open ? 'auto' : 'none',
        transition: 'opacity 0.2s', zIndex: 60,
      }} />
      {/* Sheet */}
      <div style={{
        position: 'absolute', left: 0, right: 0, bottom: 0, height,
        background: pal.bg, borderTopLeftRadius: 24, borderTopRightRadius: 24,
        transform: open ? 'translateY(0)' : 'translateY(100%)',
        transition: 'transform 0.28s cubic-bezier(.3,.7,.4,1)',
        zIndex: 65, overflow: 'hidden', display: 'flex', flexDirection: 'column',
        boxShadow: '0 -10px 30px rgba(0,0,0,0.18)',
      }}>
        <div style={{ display: 'flex', justifyContent: 'center', paddingTop: 8 }}>
          <div style={{ width: 40, height: 5, borderRadius: 3, background: pal.ink3, opacity: 0.4 }} />
        </div>
        {children}
      </div>
    </>
  );
}

// ──────────────────────────────────────────────────────────────────────────
// Flight Edit screen — hero route at top, sectioned form below
// ──────────────────────────────────────────────────────────────────────────
function FlightDetail({ pal, onClose }) {
  const f = HU_FLIGHT;
  const [setTime, setSetTime] = React.useState(true);
  return (
    <>
      {/* Header */}
      <div style={{
        display: 'flex', alignItems: 'center', justifyContent: 'space-between',
        padding: '14px 18px 10px',
      }}>
        <button onClick={onClose} style={{
          background: 'none', border: 'none', color: pal.accent,
          fontSize: 17, fontWeight: 400, cursor: 'pointer', padding: 0,
        }}>Cancel</button>
        <div style={{ fontSize: 16, fontWeight: 600, color: pal.ink, letterSpacing: -0.2 }}>
          Edit Flight
        </div>
        <button style={{
          background: pal.accent, color: pal.onAccent,
          border: 'none', borderRadius: 999, padding: '7px 14px',
          fontSize: 14, fontWeight: 600, cursor: 'pointer',
        }}>Save</button>
      </div>

      <div style={{ flex: 1, overflowY: 'auto', padding: '8px 0 40px' }} className="hu-scroll">
        {/* Hero route card */}
        <div style={{
          margin: '4px 16px 16px', padding: '18px 18px 16px', borderRadius: 22,
          background: 'linear-gradient(135deg, #1a2a44, #2e5b9b)',
          color: '#fff', position: 'relative', overflow: 'hidden',
        }}>
          {/* Decorative arc */}
          <svg viewBox="0 0 320 60" style={{ position: 'absolute', left: 18, right: 18, top: 70,
                                              width: 'calc(100% - 36px)', height: 60, opacity: 0.35 }}>
            <path d="M0,55 Q160,-15 320,55" stroke="#fff" strokeWidth="1.5" strokeDasharray="3 4" fill="none" />
            <circle cx="0" cy="55" r="3.5" fill="#fff" />
            <circle cx="320" cy="55" r="3.5" fill="#fff" />
          </svg>

          {/* Airline row */}
          <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginBottom: 14 }}>
            <div style={{
              width: 32, height: 32, borderRadius: 8,
              background: '#fff', color: '#1a2a44',
              display: 'flex', alignItems: 'center', justifyContent: 'center',
              fontSize: 13, fontWeight: 700, letterSpacing: -0.3,
            }}>{f.airlineCode}</div>
            <div style={{ minWidth: 0 }}>
              <div style={{ fontSize: 13, fontWeight: 600, letterSpacing: -0.1 }}>{f.airline}</div>
              <div style={{ fontSize: 11, opacity: 0.7, fontVariantNumeric: 'tabular-nums' }}>
                {f.flightNo} · {f.cabin}
              </div>
            </div>
            <div style={{ flex: 1 }} />
            <div style={{
              padding: '4px 10px', borderRadius: 999,
              background: 'rgba(255,255,255,0.18)',
              fontSize: 11, fontWeight: 600, letterSpacing: '0.05em',
            }}>
              {f.duration}
            </div>
          </div>

          {/* Origin → Destination */}
          <div style={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between', paddingTop: 8 }}>
            <div>
              <div style={{ fontSize: 38, fontWeight: 700, letterSpacing: -1, lineHeight: 1 }}>{f.origin.code}</div>
              <div style={{ fontSize: 12, opacity: 0.78, marginTop: 4 }}>{f.origin.city}</div>
              <div style={{ fontSize: 11, opacity: 0.65, marginTop: 1 }}>{f.origin.time} · {f.origin.date}</div>
            </div>
            <div style={{ alignSelf: 'center', paddingTop: 8 }}>
              <Ico.airplane s={22} c="#fff" />
            </div>
            <div style={{ textAlign: 'right' }}>
              <div style={{ fontSize: 38, fontWeight: 700, letterSpacing: -1, lineHeight: 1 }}>{f.dest.code}</div>
              <div style={{ fontSize: 12, opacity: 0.78, marginTop: 4 }}>{f.dest.city}</div>
              <div style={{ fontSize: 11, opacity: 0.65, marginTop: 1 }}>{f.dest.time} · {f.dest.date} <span style={{ opacity: 0.6 }}>+1</span></div>
            </div>
          </div>
        </div>

        {/* Schedule */}
        <HuEyebrow pal={pal}>Schedule</HuEyebrow>
        <HuCard pal={pal}>
          <HuRow pal={pal}>
            <div style={{ flex: 1, fontSize: 16, color: pal.ink }}>Set departure time</div>
            <HuToggle on={setTime} pal={pal} onChange={setSetTime} />
          </HuRow>
          <HuRow pal={pal} divider={false}>
            <div style={{ flex: 1, fontSize: 16, color: pal.ink }}>Departure</div>
            <div style={{ padding: '4px 12px', borderRadius: 8, background: pal.surfaceAlt,
                          fontSize: 15, color: pal.ink, fontVariantNumeric: 'tabular-nums' }}>
              2:00 PM
            </div>
          </HuRow>
        </HuCard>

        {/* Flight details — text fields */}
        <HuEyebrow pal={pal}>Flight Details</HuEyebrow>
        <HuCard pal={pal}>
          <HuField pal={pal} label="Airline"   value={f.airline} />
          <HuField pal={pal} label="Flight #"  value={f.flightNo} />
          <HuFieldRow pal={pal}>
            <HuField pal={pal} label="From" value={f.origin.code} inline />
            <Ico.arrowRight s={16} c={pal.ink3} />
            <HuField pal={pal} label="To"   value={f.dest.code} inline />
          </HuFieldRow>
          <HuFieldRow pal={pal} last>
            <HuField pal={pal} label="Seat"  value={f.seat} inline />
            <HuField pal={pal} label="Cabin" value={f.cabin} inline />
          </HuFieldRow>
        </HuCard>

        {/* Confirmation */}
        <HuEyebrow pal={pal}>Confirmation</HuEyebrow>
        <HuCard pal={pal}>
          <HuField pal={pal} label="Confirmation #" value={f.conf} last />
        </HuCard>

        {/* Notes */}
        <HuEyebrow pal={pal}>Notes</HuEyebrow>
        <HuCard pal={pal}>
          <div style={{ padding: '12px 14px', fontSize: 15, color: pal.ink, lineHeight: 1.45 }}>
            {f.notes}
          </div>
        </HuCard>
      </div>
    </>
  );
}

function HuToggle({ on, pal, onChange }) {
  return (
    <button onClick={() => onChange(!on)} style={{
      position: 'relative', width: 50, height: 30, borderRadius: 999, border: 'none',
      background: on ? '#34c759' : 'rgba(120,120,128,0.18)', cursor: 'pointer',
      transition: 'background 0.18s', padding: 0,
    }}>
      <span style={{
        position: 'absolute', top: 2, left: on ? 22 : 2, width: 26, height: 26, borderRadius: 13,
        background: '#fff', transition: 'left 0.18s',
        boxShadow: '0 2px 6px rgba(0,0,0,0.2), 0 0 0 0.5px rgba(0,0,0,0.04)',
      }} />
    </button>
  );
}

function HuField({ pal, label, value, last = false, inline = false }) {
  if (inline) {
    return (
      <div style={{ flex: 1, minWidth: 0 }}>
        <div style={{ fontSize: 11, fontWeight: 600, color: pal.ink3, letterSpacing: '0.08em',
                      textTransform: 'uppercase' }}>{label}</div>
        <div style={{ fontSize: 16, color: pal.ink, fontWeight: 500, marginTop: 1, letterSpacing: -0.2 }}>{value}</div>
      </div>
    );
  }
  return (
    <div style={{ padding: '10px 14px',
                  borderBottom: last ? 'none' : '0.5px solid ' + pal.divider }}>
      <div style={{ fontSize: 11, fontWeight: 600, color: pal.ink3, letterSpacing: '0.08em',
                    textTransform: 'uppercase' }}>{label}</div>
      <div style={{ fontSize: 16, color: pal.ink, marginTop: 2 }}>{value}</div>
    </div>
  );
}

function HuFieldRow({ children, pal, last = false }) {
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 14, padding: '10px 14px',
                  borderBottom: last ? 'none' : '0.5px solid ' + pal.divider }}>
      {children}
    </div>
  );
}

// ──────────────────────────────────────────────────────────────────────────
// Vault screen — biometric chrome, stacked cards, grouped loyalty programs
// ──────────────────────────────────────────────────────────────────────────
function VaultScreen({ pal }) {
  return (
    <HuScroll pal={pal}>
      <HuNavTop title="Vault" pal={pal}
        trailing={<>
          <HuIconButton icon={Ico.faceid} pal={pal} />
          <HuIconButton icon={Ico.plus} pal={pal} />
        </>}
      />

      {/* Biometric reassurance strip */}
      <div style={{
        margin: '0 16px 16px', padding: '12px 14px', borderRadius: 14,
        background: pal.surfaceAlt,
        display: 'flex', alignItems: 'center', gap: 10,
      }}>
        <Ico.lock s={16} c={pal.ink2} sw={2} />
        <div style={{ fontSize: 13, color: pal.ink2, fontWeight: 500 }}>
          Encrypted in iCloud Keychain · unlocked with Face ID
        </div>
      </div>

      {/* Identity cards — stacked wallet style */}
      <HuEyebrow pal={pal} action="Edit">Identity</HuEyebrow>
      <div style={{ margin: '0 16px 8px', display: 'flex', flexDirection: 'column', gap: 10 }}>
        <HuIdCard pal={pal} kind="passport"
                  title="US Passport" subtitle="Exp Aug 12, 2031"
                  meta="A1234567" gradient="linear-gradient(135deg, #2A3D5C, #4A6DA8)" />
        <HuIdCard pal={pal} kind="ktn"
                  title="TSA PreCheck · KTN" subtitle="Valid through 2029"
                  meta="••• 4821" gradient="linear-gradient(135deg, #6A4A8E, #A47EC9)" />
        <HuIdCard pal={pal} kind="globe"
                  title="Global Entry" subtitle="Membership active"
                  meta="PASSID 9921" gradient="linear-gradient(135deg, #1F5040, #4A8E73)" />
      </div>

      {/* Airline programs */}
      <HuEyebrow pal={pal} action="Add">Airline Miles</HuEyebrow>
      <HuCard pal={pal}>
        {HU_VAULT.airline.map((p, i) => <HuProgramRow key={p.name} prog={p}
                                          pal={pal} last={i === HU_VAULT.airline.length - 1} />)}
      </HuCard>

      <HuEyebrow pal={pal} action="Add">Hotels</HuEyebrow>
      <HuCard pal={pal}>
        {HU_VAULT.hotel.map((p, i) => <HuProgramRow key={p.name} prog={p}
                                        pal={pal} last={i === HU_VAULT.hotel.length - 1} />)}
      </HuCard>

      <HuEyebrow pal={pal} action="Add">Car Rental</HuEyebrow>
      <HuCard pal={pal}>
        {HU_VAULT.car.map((p, i) => <HuProgramRow key={p.name} prog={p}
                                      pal={pal} last={i === HU_VAULT.car.length - 1} />)}
      </HuCard>

      <HuEyebrow pal={pal} action="Add">Emergency Contacts</HuEyebrow>
      <HuCard pal={pal}>
        {HU_VAULT.contacts.map((c, i) => (
          <HuRow key={c.name} pal={pal} divider={i !== HU_VAULT.contacts.length - 1}>
            <div style={{
              width: 36, height: 36, borderRadius: 18, background: pal.surfaceAlt,
              display: 'flex', alignItems: 'center', justifyContent: 'center',
            }}>
              <Ico.user s={20} c={pal.ink2} sw={1.85} />
            </div>
            <div style={{ flex: 1, minWidth: 0 }}>
              <div style={{ fontSize: 15, fontWeight: 600, color: pal.ink }}>{c.name}</div>
              <div style={{ fontSize: 12, color: pal.ink2, marginTop: 1 }}>{c.detail}</div>
            </div>
            <Ico.chevron s={14} c={pal.ink3} sw={2.5} />
          </HuRow>
        ))}
      </HuCard>

      <div style={{ height: 40 }} />
    </HuScroll>
  );
}

function HuIdCard({ pal, kind, title, subtitle, meta, gradient }) {
  return (
    <div style={{
      padding: '14px 16px', borderRadius: 18, background: gradient,
      color: '#fff', position: 'relative', overflow: 'hidden',
      boxShadow: '0 6px 18px rgba(0,0,0,0.12)',
    }}>
      {/* Subtle pattern */}
      <div style={{
        position: 'absolute', right: -30, top: -30, width: 140, height: 140, borderRadius: 70,
        background: 'rgba(255,255,255,0.08)',
      }} />
      <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginBottom: 12 }}>
        <div style={{
          width: 30, height: 30, borderRadius: 8,
          background: 'rgba(255,255,255,0.18)',
          display: 'flex', alignItems: 'center', justifyContent: 'center',
        }}>
          {Ico[kind === 'passport' ? 'passport' : kind === 'globe' ? 'globe' : 'shield']({ s: 16, c: '#fff', sw: 2 })}
        </div>
        <div style={{ flex: 1 }}>
          <div style={{ fontSize: 14, fontWeight: 600, letterSpacing: -0.1 }}>{title}</div>
          <div style={{ fontSize: 11, opacity: 0.7 }}>{subtitle}</div>
        </div>
        <Ico.chevron s={14} c="rgba(255,255,255,0.55)" sw={2.5} />
      </div>
      <div style={{ fontSize: 18, fontWeight: 600, letterSpacing: 1, fontVariantNumeric: 'tabular-nums' }}>
        {meta}
      </div>
    </div>
  );
}

function HuProgramRow({ prog, pal, last }) {
  return (
    <HuRow pal={pal} divider={!last}>
      <div style={{
        width: 36, height: 36, borderRadius: 9, background: pal.surfaceAlt,
        display: 'flex', alignItems: 'center', justifyContent: 'center',
        fontSize: 12, fontWeight: 700, color: pal.ink, letterSpacing: 0.2,
      }}>{prog.initials}</div>
      <div style={{ flex: 1, minWidth: 0 }}>
        <div style={{ fontSize: 15, fontWeight: 600, color: pal.ink, letterSpacing: -0.1 }}>{prog.name}</div>
        <div style={{ fontSize: 12, color: pal.ink2, marginTop: 1 }}>{prog.detail}</div>
      </div>
      <Ico.chevron s={14} c={pal.ink3} sw={2.5} />
    </HuRow>
  );
}

// ──────────────────────────────────────────────────────────────────────────
// Settings screen — grouped list, system-style
// ──────────────────────────────────────────────────────────────────────────
function SettingsScreen({ pal, openPaywall }) {
  return (
    <HuScroll pal={pal}>
      <HuNavTop title="Settings" pal={pal} />

      {/* Pro upsell card */}
      <div onClick={openPaywall} style={{
        margin: '0 16px 8px', padding: '16px 16px', borderRadius: 18,
        background: 'linear-gradient(135deg, ' + pal.accent + ', oklch(0.5 0.12 25))',
        color: '#fff', cursor: 'pointer', position: 'relative', overflow: 'hidden',
      }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
          <Ico.sparkleFill s={20} c="#fff" />
          <div style={{ fontSize: 14, fontWeight: 700, letterSpacing: '0.04em', textTransform: 'uppercase' }}>
            HappenUpon Pro
          </div>
        </div>
        <div style={{ fontSize: 22, fontWeight: 700, marginTop: 8, letterSpacing: -0.4, lineHeight: 1.15 }}>
          Unlimited trips, email auto-parse, and more.
        </div>
        <div style={{ marginTop: 12, display: 'inline-flex', alignItems: 'center', gap: 6,
                      padding: '7px 14px', borderRadius: 999,
                      background: 'rgba(255,255,255,0.2)', backdropFilter: 'blur(20px)',
                      fontSize: 13, fontWeight: 600 }}>
          See plans <Ico.chevron s={12} c="#fff" sw={2.5} />
        </div>
      </div>

      <HuEyebrow pal={pal}>Account</HuEyebrow>
      <HuCard pal={pal}>
        <HuSettingsRow pal={pal} icon={Ico.user}     label="Your account"  detail="sam@example.com" />
        <HuSettingsRow pal={pal} icon={Ico.sparkle}  label="Subscription"  detail="Free" />
        <HuSettingsRow pal={pal} icon={Ico.inbox}    label="Restore purchases" last />
      </HuCard>

      <HuEyebrow pal={pal}>Parsing</HuEyebrow>
      <HuCard pal={pal}>
        <HuSettingsRow pal={pal} icon={Ico.note}     label="OpenAI API key" detail="Set" />
        <HuSettingsRow pal={pal} icon={Ico.sparkle}  label="Auto-parse model" detail="GPT-4o" last />
      </HuCard>

      <HuEyebrow pal={pal}>Appearance</HuEyebrow>
      <HuCard pal={pal}>
        <HuSettingsRow pal={pal} icon={Ico.sun}      label="Appearance"     detail="System" />
        <HuSettingsRow pal={pal} icon={Ico.map}      label="Map style"      detail="Standard" last />
      </HuCard>

      <HuEyebrow pal={pal}>About</HuEyebrow>
      <HuCard pal={pal}>
        <HuSettingsRow pal={pal} icon={Ico.shield}   label="Privacy" />
        <HuSettingsRow pal={pal} icon={Ico.note}     label="Terms & licenses" last />
      </HuCard>

      <div style={{ textAlign: 'center', fontSize: 12, color: pal.ink3, padding: '20px 0 40px' }}>
        HappenUpon · v2.4.0 · Made with care
      </div>
    </HuScroll>
  );
}

function HuSettingsRow({ pal, icon, label, detail, last = false }) {
  const I = icon;
  return (
    <div style={{
      padding: '12px 14px', display: 'flex', alignItems: 'center', gap: 12,
      borderBottom: last ? 'none' : '0.5px solid ' + pal.divider, cursor: 'pointer',
    }}>
      <div style={{
        width: 30, height: 30, borderRadius: 8, background: pal.surfaceAlt,
        display: 'flex', alignItems: 'center', justifyContent: 'center',
      }}>
        <I s={17} c={pal.ink2} sw={1.85} />
      </div>
      <div style={{ flex: 1, fontSize: 16, color: pal.ink }}>{label}</div>
      {detail && <div style={{ fontSize: 14, color: pal.ink3 }}>{detail}</div>}
      <Ico.chevron s={13} c={pal.ink3} sw={2.5} />
    </div>
  );
}

// ──────────────────────────────────────────────────────────────────────────
// Paywall (modal sheet content)
// ──────────────────────────────────────────────────────────────────────────
function Paywall({ pal, onClose }) {
  const [plan, setPlan] = React.useState('yearly');
  const plans = [
    { id: 'monthly', label: 'Monthly',   price: '$3.99', sub: 'per month, billed monthly' },
    { id: 'yearly',  label: 'Yearly',    price: '$24',   sub: 'per year — save 50%', best: true },
    { id: 'life',    label: 'Lifetime',  price: '$79',   sub: 'one-time, yours forever' },
  ];
  return (
    <>
      <div style={{ position: 'absolute', top: 6, right: 14, zIndex: 1 }}>
        <button onClick={onClose} style={{
          width: 32, height: 32, borderRadius: 16, border: 'none',
          background: pal.surfaceAlt, cursor: 'pointer',
          display: 'flex', alignItems: 'center', justifyContent: 'center',
        }}>
          <Ico.close s={16} c={pal.ink2} sw={2.2} />
        </button>
      </div>
      <div style={{ flex: 1, overflowY: 'auto', padding: '20px 22px 16px' }} className="hu-scroll">
        <div style={{
          width: 64, height: 64, borderRadius: 18,
          background: 'linear-gradient(135deg, ' + pal.accent + ', oklch(0.5 0.12 25))',
          display: 'flex', alignItems: 'center', justifyContent: 'center',
          margin: '8px 0 14px',
        }}>
          <Ico.sparkleFill s={32} c="#fff" />
        </div>
        <div style={{ fontSize: 30, fontWeight: 700, color: pal.ink, letterSpacing: -0.6, lineHeight: 1.05 }}>
          Travel without limits.
        </div>
        <div style={{ fontSize: 15, color: pal.ink2, marginTop: 6, lineHeight: 1.4, textWrap: 'pretty' }}>
          Unlimited trips, automatic booking parsing, document vault, and PDF export.
        </div>

        {/* Plan cards */}
        <div style={{ display: 'flex', flexDirection: 'column', gap: 10, marginTop: 22 }}>
          {plans.map(p => {
            const active = plan === p.id;
            return (
              <button key={p.id} onClick={() => setPlan(p.id)} style={{
                textAlign: 'left', cursor: 'pointer',
                padding: '14px 16px', borderRadius: 16,
                background: pal.surface,
                border: '1.5px solid ' + (active ? pal.accent : 'transparent'),
                boxShadow: active ? '0 0 0 4px ' + pal.accent + '22' : '0 1px 2px rgba(0,0,0,0.04), 0 0 0 0.5px rgba(0,0,0,0.04)',
                display: 'flex', alignItems: 'center', gap: 12, position: 'relative',
              }}>
                <div style={{
                  width: 22, height: 22, borderRadius: 11,
                  border: '2px solid ' + (active ? pal.accent : pal.ink3),
                  background: active ? pal.accent : 'transparent',
                  display: 'flex', alignItems: 'center', justifyContent: 'center',
                  flexShrink: 0,
                }}>
                  {active && <Ico.check s={12} c="#fff" sw={3} />}
                </div>
                <div style={{ flex: 1 }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
                    <span style={{ fontSize: 17, fontWeight: 600, color: pal.ink, letterSpacing: -0.2 }}>{p.label}</span>
                    {p.best && (
                      <span style={{
                        padding: '2px 7px', borderRadius: 999, fontSize: 9.5, fontWeight: 700,
                        background: pal.accent, color: pal.onAccent, letterSpacing: '0.08em',
                      }}>BEST VALUE</span>
                    )}
                  </div>
                  <div style={{ fontSize: 13, color: pal.ink3, marginTop: 1 }}>{p.sub}</div>
                </div>
                <div style={{ fontSize: 18, fontWeight: 700, color: pal.ink, letterSpacing: -0.3 }}>{p.price}</div>
              </button>
            );
          })}
        </div>

        {/* Feature list */}
        <div style={{ marginTop: 22, padding: '14px 16px', borderRadius: 16, background: pal.surface }}>
          {[
            'Unlimited trips & itinerary items',
            'Automatic booking email parsing',
            'Encrypted document vault',
            'PDF export & offline access',
            'iCloud trip sharing',
            'Priority support',
          ].map(line => (
            <div key={line} style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '6px 0' }}>
              <div style={{
                width: 20, height: 20, borderRadius: 10, background: pal.accentSoft,
                display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0,
              }}>
                <Ico.check s={12} c={pal.accent} sw={3} />
              </div>
              <div style={{ fontSize: 14, color: pal.ink }}>{line}</div>
            </div>
          ))}
        </div>
      </div>

      {/* CTA */}
      <div style={{ padding: '12px 22px 28px', borderTop: '0.5px solid ' + pal.divider, background: pal.bg }}>
        <button style={{
          width: '100%', padding: '15px 16px', borderRadius: 16, border: 'none',
          background: pal.accent, color: pal.onAccent,
          fontSize: 16, fontWeight: 700, cursor: 'pointer', letterSpacing: -0.1,
          boxShadow: '0 8px 18px ' + pal.accent + '40',
        }}>
          Start free 7-day trial
        </button>
        <div style={{ textAlign: 'center', fontSize: 11, color: pal.ink3, marginTop: 10 }}>
          Auto-renews · cancel anytime in Settings · restore purchases
        </div>
      </div>
    </>
  );
}

// Gallery — quick placeholder
function GalleryScreen({ pal }) {
  return (
    <HuScroll pal={pal}>
      <HuNavTop title="Gallery" pal={pal}
        trailing={<HuIconButton icon={Ico.plus} pal={pal} />} />
      <div style={{ padding: '0 16px' }}>
        {[
          { name: 'Nashville', emoji: '🎸', photo: HU_PHOTOS.nashville, count: 12 },
          { name: 'Lisbon',    emoji: '🇵🇹', photo: HU_PHOTOS.lisbon, count: 38 },
          { name: 'Iceland Ring Road', emoji: '🌋', photo: HU_PHOTOS.iceland, count: 64 },
        ].map(g => (
          <div key={g.name} style={{
            marginBottom: 12, borderRadius: 18, overflow: 'hidden',
            background: pal.surface,
            boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 0 0 0.5px rgba(0,0,0,0.04)',
          }}>
            <HuPhoto src={g.photo} fallbackHue={30} style={{ height: 140 }}
                     overlay="linear-gradient(180deg, rgba(0,0,0,0) 40%, rgba(0,0,0,0.55))" >
              <div style={{ position: 'absolute', left: 14, bottom: 12, color: '#fff' }}>
                <div style={{ fontSize: 18, fontWeight: 700, letterSpacing: -0.3 }}>
                  {g.emoji} {g.name}
                </div>
                <div style={{ fontSize: 12, opacity: 0.85 }}>{g.count} photos</div>
              </div>
            </HuPhoto>
          </div>
        ))}
      </div>
    </HuScroll>
  );
}

Object.assign(window, {
  HuSheet, FlightDetail, VaultScreen, SettingsScreen, Paywall, GalleryScreen,
  HuToggle, HuField, HuFieldRow, HuIdCard, HuProgramRow, HuSettingsRow,
});
