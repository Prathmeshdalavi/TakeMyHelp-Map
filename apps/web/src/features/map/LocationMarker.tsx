import { AdvancedMarker } from '@vis.gl/react-google-maps';
import type { LatLng } from '@takemyhelp/map-types';
import { Icon } from '../../components/Icon';

/** The customer's selected location. Draggable when `onDragEnd` is supplied. */
export function LocationMarker({
  position,
  onDragEnd,
  tone = 'accent',
  label = 'Selected location',
}: {
  position: LatLng;
  onDragEnd?: (position: LatLng) => void;
  tone?: 'accent' | 'dark';
  label?: string;
}) {
  return (
    <AdvancedMarker
      position={position}
      title={label}
      zIndex={20}
      draggable={Boolean(onDragEnd)}
      onDragEnd={(e) => {
        const ll = e.latLng;
        if (ll && onDragEnd) onDragEnd({ lat: ll.lat(), lng: ll.lng() });
      }}
    >
      <div className={`tmh-pin tmh-pin--${tone}`}>
        <span className="tmh-pin__pulse" />
        <span className="tmh-pin__dot">
          <Icon name="home" size={14} />
        </span>
      </div>
    </AdvancedMarker>
  );
}
