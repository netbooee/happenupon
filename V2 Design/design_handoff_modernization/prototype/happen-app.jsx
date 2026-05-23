// Main app — routing across screens + Tweaks panel.

const TWEAK_DEFAULTS = /*EDITMODE-BEGIN*/{
  "palette": "dusk",
  "dayLayout": "timeline",
  "nowStyle": "cinematic",
  "showPro": true
}/*EDITMODE-END*/;

function App() {
  const [t, setTweak] = useTweaks(TWEAK_DEFAULTS);
  const pal = HU_PALETTES[t.palette] || HU_PALETTES.dusk;

  const [tab, setTab] = React.useState('trips');           // tab (Trips / Gallery / Vault / Settings)
  const [tripId, setTripId] = React.useState(null);        // open trip detail
  const [itemOpen, setItemOpen] = React.useState(false);   // flight edit sheet
  const [paywallOpen, setPaywallOpen] = React.useState(false);

  const trip = tripId ? HU_TRIPS.find(x => x.id === tripId) : null;

  const openTrip = (id) => setTripId(id);
  const closeTrip = () => setTripId(null);
  const openItem = (it) => { if (['flight','transport','hotel','restaurant','place','journal'].includes(it.type)) setItemOpen(true); };
  const closeItem = () => setItemOpen(false);

  // Map URL-ish state to a current screen
  let screen = null;
  if (trip) {
    screen = <TripDetail trip={trip} pal={pal} onBack={closeTrip}
                         onOpenItem={openItem} layout={t.dayLayout} />;
  } else if (tab === 'trips') {
    screen = <TripsScreen pal={pal} openTrip={openTrip}
                          openPaywall={() => setPaywallOpen(true)} />;
  } else if (tab === 'gallery') {
    screen = <GalleryScreen pal={pal} />;
  } else if (tab === 'vault') {
    screen = <VaultScreen pal={pal} />;
  } else if (tab === 'settings') {
    screen = <SettingsScreen pal={pal} openPaywall={() => setPaywallOpen(true)} />;
  }

  // Hide tab bar on trip detail (it has its own context)
  const showTabBar = !trip;

  return (
    <div style={{
      minHeight: '100vh', display: 'flex', alignItems: 'center', justifyContent: 'center',
      background: 'radial-gradient(ellipse at 50% 0%, #ece6dc 0%, #cbc4b8 50%, #b5ad9f 100%)',
      padding: 40, boxSizing: 'border-box',
    }}>
      <HuFrame>
        {screen}

        {showTabBar && <HuTabBar active={tab} onNav={setTab} pal={pal} />}

        {/* Flight edit sheet */}
        <HuSheet open={itemOpen} onClose={closeItem} pal={pal} height="94%">
          {itemOpen && <FlightDetail pal={pal} onClose={closeItem} />}
        </HuSheet>

        {/* Paywall sheet */}
        <HuSheet open={paywallOpen} onClose={() => setPaywallOpen(false)} pal={pal} height="94%">
          {paywallOpen && <Paywall pal={pal} onClose={() => setPaywallOpen(false)} />}
        </HuSheet>
      </HuFrame>

      <TweaksPanel title="HappenUpon Tweaks">
        <TweakSection label="Theme" />
        <TweakRadio label="Palette" value={t.palette}
                    options={['dusk', 'tide', 'stock']}
                    onChange={(v) => setTweak('palette', v)} />
        <TweakSection label="Day view" />
        <TweakSelect label="Layout" value={t.dayLayout}
                     options={['timeline', 'stack', 'grouped']}
                     onChange={(v) => setTweak('dayLayout', v)} />
        <TweakSection label="Navigation" />
        <TweakRadio label="Tab" value={tab}
                    options={['trips','vault','settings']}
                    onChange={(v) => { setTripId(null); setTab(v); }} />
        <TweakButton label="Open Japan trip → Day 2" onClick={() => openTrip('japan')} />
        <TweakButton label="Open flight editor" onClick={() => setItemOpen(true)} />
        <TweakButton label="Show paywall" onClick={() => setPaywallOpen(true)} />
      </TweaksPanel>
    </div>
  );
}

ReactDOM.createRoot(document.getElementById('root')).render(<App />);
