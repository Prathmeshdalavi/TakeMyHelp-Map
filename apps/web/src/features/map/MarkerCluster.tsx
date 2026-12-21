import { useMap } from '@vis.gl/react-google-maps';
import { MarkerClusterer, type Renderer } from '@googlemaps/markerclusterer';
import { useCallback, useEffect, useRef } from 'react';
import type { ExpertViewModel, LatLng } from '@takemyhelp/map-types';
import { WorkerMarker } from './WorkerMarker';

export interface MappedWorker {
  expert: ExpertViewModel;
  position: LatLng;
}

const clusterRenderer: Renderer = {
  render: ({ count, position }) => {
    const el = document.createElement('div');
    el.className = 'tmh-cluster';
    el.textContent = String(count);
    return new google.maps.marker.AdvancedMarkerElement({
      position,
      content: el,
      zIndex: 10 + count,
    });
  },
};

/** Groups nearby worker markers. Renders nothing when no approved coordinates exist. */
export function MarkerCluster({
  workers,
  onSelect,
}: {
  workers: MappedWorker[];
  onSelect?: (e: ExpertViewModel) => void;
}) {
  const map = useMap();
  const clusterer = useRef<MarkerClusterer | null>(null);
  const markers = useRef<Record<string, google.maps.marker.AdvancedMarkerElement>>({});

  useEffect(() => {
    if (!map) return;
    clusterer.current ??= new MarkerClusterer({ map, renderer: clusterRenderer });
    return () => {
      clusterer.current?.clearMarkers();
      clusterer.current?.setMap(null);
      clusterer.current = null;
    };
  }, [map]);

  const setMarkerRef = useCallback(
    (marker: google.maps.marker.AdvancedMarkerElement | null, key: string) => {
      const known = markers.current[key];
      if (marker && !known) {
        markers.current[key] = marker;
        clusterer.current?.addMarker(marker);
      } else if (!marker && known) {
        delete markers.current[key];
        clusterer.current?.removeMarker(known);
      }
    },
    [],
  );

  if (workers.length === 0) return null;
  return (
    <>
      {workers.map((w) => (
        <WorkerMarker
          key={w.expert.id}
          expert={w.expert}
          position={w.position}
          setMarkerRef={setMarkerRef}
          {...(onSelect ? { onSelect } : {})}
        />
      ))}
    </>
  );
}
