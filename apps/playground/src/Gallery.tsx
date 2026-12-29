import { useState } from 'react';
import '../../web/src/styles/maps.css';
import { ContextBar } from '../../web/src/features/place/ContextBar';
import { LocationHeader } from '../../web/src/components/LocationHeader';
import { ResponsiveBottomSheet, type SheetSnap } from '../../web/src/components/ui';
import { NearbyWorkersPanel } from '../../web/src/features/nearby/NearbyWorkersPanel';
import { PlaceDetailsCard } from '../../web/src/features/place/PlaceDetailsCard';
import type { ExpertViewModel } from '@takemyhelp/map-types';

/** SAMPLE DATA – design preview only. Real data comes from the host app and backend. */
const SAMPLE_EXPERTS: ExpertViewModel[] = [
  {
    id: '1',
    name: 'Sample Helper A',
    subtitle: 'Home cleaning',
    distanceKm: 0.8,
    rating: 4.8,
    availability: 'available',
    availabilityLabel: 'Available',
    raw: {},
  },
  {
    id: '2',
    name: 'Sample Helper B',
    subtitle: 'Plumbing',
    distanceKm: 1.6,
    rating: 4.6,
    availability: 'available',
    availabilityLabel: 'Available',
    raw: {},
  },
  {
    id: '3',
    name: 'Sample Helper C',
    subtitle: 'Electrician',
    distanceKm: 2.4,
    availability: 'busy',
    availabilityLabel: 'Busy',
    raw: {},
  },
];

function MapBackdrop({ children }: { children?: React.ReactNode }) {
  const blocks: Array<[number, number, number, number]> = [
    [10, 150, 70, 60],
    [100, 165, 55, 50],
    [10, 250, 60, 50],
    [100, 245, 55, 70],
    [200, 130, 50, 45],
    [300, 150, 80, 55],
    [300, 240, 75, 60],
    [205, 250, 60, 55],
    [10, 345, 70, 60],
    [100, 350, 60, 55],
    [205, 345, 65, 60],
    [300, 345, 80, 60],
    [10, 60, 80, 50],
    [110, 55, 60, 48],
    [210, 40, 60, 55],
    [300, 55, 80, 55],
  ];
  return (
    <svg
      className="tmh-map"
      viewBox="0 0 390 844"
      preserveAspectRatio="xMidYMid slice"
      aria-hidden="true"
    >
      <rect width="390" height="844" fill="#eeece8" />
      {blocks.map(([x, y, w, h]) => (
        <rect key={`${x}-${y}`} x={x} y={y} width={w} height={h} rx="5" fill="#e6e3de" />
      ))}
      <path
        d="M-20 430 C 80 410, 140 470, 230 450 S 380 400, 420 430 L420 480 C 380 450, 290 500, 220 495 S 70 455, -20 480Z"
        fill="#cfe0ea"
      />
      <path d="M205 110 L292 92 L312 172 L228 192Z" fill="#d6e6cf" />
      <g fill="#c4dcbd">
        <circle cx="228" cy="128" r="6" />
        <circle cx="262" cy="118" r="5" />
        <circle cx="285" cy="150" r="6" />
        <circle cx="246" cy="168" r="5" />
      </g>
      <g stroke="#dcd9d3" strokeWidth="13" fill="none" strokeLinecap="round">
        <path d="M-10 130 L400 50" />
        <path d="M-10 230 L400 150" />
        <path d="M-10 330 L400 235" />
        <path d="M95 -10 L120 520" />
        <path d="M195 -10 L215 520" />
        <path d="M295 -10 L300 520" />
      </g>
      <g stroke="#fff" strokeWidth="10" fill="none" strokeLinecap="round">
        <path d="M-10 130 L400 50" />
        <path d="M-10 230 L400 150" />
        <path d="M-10 330 L400 235" />
        <path d="M95 -10 L120 520" />
        <path d="M195 -10 L215 520" />
        <path d="M295 -10 L300 520" />
      </g>
      <path d="M-10 190 L400 100" stroke="#ffe9d1" strokeWidth="16" fill="none" />
      <g fontFamily="system-ui" fontSize="8" fill="#9a968f" letterSpacing=".6">
        <text x="30" y="118" transform="rotate(-11 30 118)">
          17TH MAIN
        </text>
        <text x="250" y="212" transform="rotate(-11 250 212)">
          2ND CROSS RD
        </text>
        <text x="100" y="300" transform="rotate(87 100 300)">
          5TH BLOCK
        </text>
      </g>
      {children}
    </svg>
  );
}

function HomeScreen() {
  const [snap, setSnap] = useState<SheetSnap>('half');
  const [searching, setSearching] = useState(false);
  return (
    <>
      <MapBackdrop>
        <circle
          cx="195"
          cy="250"
          r="120"
          fill="#ff7900"
          fillOpacity=".07"
          stroke="#f58220"
          strokeOpacity=".55"
        />
        {[
          [110, 170],
          [270, 190],
          [130, 330],
          [260, 320],
        ].map(([x, y]) => (
          <circle
            key={`${x}${y}`}
            cx={x}
            cy={y}
            r="9"
            fill="#fff"
            stroke="#ff7900"
            strokeWidth="3"
          />
        ))}
        <circle cx="195" cy="250" r="15" fill="#ff7900" stroke="#fff" strokeWidth="4" />
      </MapBackdrop>
      <div className="tmh-ui">
        {!searching ? (
          <LocationHeader
            label="Home"
            address="116/A, First floor, Windsor House"
            onSearchingChange={setSearching}
          >
            {() => (
              <div className="tmh-card" style={{ padding: 14 }}>
                Search opens here (needs Google Places).
              </div>
            )}
          </LocationHeader>
        ) : null}
        <ResponsiveBottomSheet isMobile snap={snap} onSnapChange={setSnap} label="Home">
          <PlaceDetailsCard
            place={{
              address: '116/A, First floor, Windsor House, 17th Main',
              location: { lat: 12.93, lng: 77.62 },
              source: 'initial',
              name: 'Home',
            }}
            onDirections={() => undefined}
            onClear={() => undefined}
          />
          <NearbyWorkersPanel
            configured
            hasLocation
            loading={false}
            error={null}
            experts={SAMPLE_EXPERTS}
            radiusKm={3}
            minRadiusKm={3}
            maxRadiusKm={5}
            onRadiusChange={() => undefined}
            onRetry={() => undefined}
          />
        </ResponsiveBottomSheet>
      </div>
    </>
  );
}

function TrackingScreen() {
  return (
    <>
      <MapBackdrop>
        <path
          d="M95 190 L95 250 L160 250 L160 300 L250 300"
          stroke="#fff"
          strokeWidth="11"
          fill="none"
          strokeLinejoin="round"
        />
        <path
          d="M95 190 L95 250 L160 250 L160 300 L250 300"
          stroke="#ff7900"
          strokeWidth="5"
          fill="none"
          strokeLinejoin="round"
          strokeLinecap="round"
        />
        <circle cx="95" cy="190" r="17" fill="#222" stroke="#fff" strokeWidth="4" />
        <circle cx="250" cy="300" r="17" fill="#ff7900" stroke="#fff" strokeWidth="4" />
      </MapBackdrop>
      {/* SAMPLE route summary. In the app these numbers come from the Routes API. */}
      <ContextBar
        place={null}
        route={{
          id: 'sample',
          label: 'Sample',
          distanceMeters: 1200,
          durationSeconds: 540,
          path: [],
          steps: [],
        }}
        routeLabel="Helper on the way"
        collapsed={false}
        alwaysVisible
      />
    </>
  );
}

export function Gallery() {
  const initial =
    new URLSearchParams(location.search).get('screen') === 'tracking' ? 'tracking' : 'home';
  const [screen, setScreen] = useState<'home' | 'tracking'>(initial);
  return (
    <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', height: '100%' }}>
      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          gap: 6,
          height: 36,
          flex: 'none',
          font: '600 11px system-ui',
          color: '#bbb',
        }}
      >
        {(['home', 'tracking'] as const).map((s) => (
          <button
            key={s}
            type="button"
            onClick={() => setScreen(s)}
            style={{
              padding: '5px 12px',
              borderRadius: 999,
              border: 0,
              background: screen === s ? '#ff7900' : '#3a3a37',
              color: '#fff',
              font: 'inherit',
            }}
          >
            {s}
          </button>
        ))}
        <span>design preview · sample data · no map</span>
      </div>
      <div
        className="tmh-root"
        style={{ width: 'min(100%, 420px)', flex: 1, maxHeight: 880, minHeight: 0 }}
      >
        {screen === 'home' ? <HomeScreen /> : <TrackingScreen />}
      </div>
    </div>
  );
}
