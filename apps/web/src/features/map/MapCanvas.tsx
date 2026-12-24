import { Map, type MapCameraChangedEvent } from '@vis.gl/react-google-maps';
import { useEffect, type ReactNode } from 'react';
import { FALLBACK_CENTER, FALLBACK_ZOOM } from '@takemyhelp/map-config';
import type { LatLng } from '@takemyhelp/map-types';

const MISSING_MAP_ID =
  'VITE_GOOGLE_MAPS_MAP_ID is not set, so custom map style and markers are unavailable.';

export function MapCanvas({
  mapId,
  center,
  children,
  onCameraChanged,
}: {
  mapId?: string | undefined;
  center?: LatLng | undefined;
  children?: ReactNode;
  onCameraChanged?: (e: MapCameraChangedEvent) => void;
}) {
  // Never substituted: DEMO_MAP_ID is used only when someone configures it as the Map ID.
  const id = mapId?.trim();

  useEffect(() => {
    if (!id) console.warn(`[takemyhelp-maps] ${MISSING_MAP_ID}`);
  }, [id]);

  return (
    <div className="tmh-map" data-testid="map-canvas">
      <Map
        {...(id ? { mapId: id } : {})}
        defaultCenter={center ?? FALLBACK_CENTER}
        defaultZoom={center ? 15 : FALLBACK_ZOOM}
        disableDefaultUI
        gestureHandling="greedy"
        clickableIcons={false}
        keyboardShortcuts
        {...(onCameraChanged ? { onCameraChanged } : {})}
      >
        {children}
      </Map>
      {!id && (
        // Lies over the map without blocking it, so a point can still be picked. A note, not an
        // alert or a status: it is a setup notice and must not be read as a failure of what the user is doing.
        <div
          role="note"
          style={{
            position: 'absolute',
            top: 8,
            left: 8,
            right: 8,
            zIndex: 1,
            padding: '8px 12px',
            textAlign: 'center',
            background: '#fff',
            borderRadius: 8,
            pointerEvents: 'none',
          }}
        >
          <strong>Map ID is missing</strong>
          <br />
          <span>{MISSING_MAP_ID}</span>
        </div>
      )}
    </div>
  );
}
