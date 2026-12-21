import { AdvancedMarker } from '@vis.gl/react-google-maps';
import type { ExpertViewModel, LatLng } from '@takemyhelp/map-types';

/**
 * Renders a worker on the map. ONLY mount this with coordinates that the backend explicitly
 * approved for display (see `resolveExpertLocation`). Never pass derived or guessed positions.
 */
export function WorkerMarker({
  expert,
  position,
  onSelect,
  setMarkerRef,
}: {
  expert: ExpertViewModel;
  position: LatLng;
  onSelect?: (expert: ExpertViewModel) => void;
  setMarkerRef?: (marker: google.maps.marker.AdvancedMarkerElement | null, key: string) => void;
}) {
  const initial = expert.name.trim().charAt(0).toUpperCase() || 'H';
  return (
    <AdvancedMarker
      position={position}
      title={expert.name}
      onClick={() => onSelect?.(expert)}
      {...(setMarkerRef
        ? {
            ref: (m: google.maps.marker.AdvancedMarkerElement | null) => setMarkerRef(m, expert.id),
          }
        : {})}
    >
      <div className="tmh-worker-pin" data-status={expert.availability}>
        {expert.avatarUrl ? <img src={expert.avatarUrl} alt="" /> : <span>{initial}</span>}
      </div>
    </AdvancedMarker>
  );
}
