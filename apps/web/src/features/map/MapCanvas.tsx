import { Map, type MapCameraChangedEvent } from '@vis.gl/react-google-maps';
import type { ReactNode } from 'react';
import { DEV_MAP_ID, FALLBACK_CENTER, FALLBACK_ZOOM } from '@takemyhelp/map-config';
import type { LatLng } from '@takemyhelp/map-types';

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
  return (
    <div className="tmh-map" data-testid="map-canvas">
      <Map
        mapId={mapId || DEV_MAP_ID}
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
    </div>
  );
}
