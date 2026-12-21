import { useEffect, useRef, useState } from 'react';
import { MAP_TYPES } from '@takemyhelp/map-config';
import type { MapTypeId } from '@takemyhelp/map-types';
import { Icon } from '../../components/Icon';

export function MapTypeSelector({
  value,
  onChange,
}: {
  value: MapTypeId;
  onChange: (id: MapTypeId) => void;
}) {
  const [open, setOpen] = useState(false);
  const ref = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (!open) return;
    const close = (e: PointerEvent) => {
      if (!ref.current?.contains(e.target as Node)) setOpen(false);
    };
    const esc = (e: KeyboardEvent) => e.key === 'Escape' && setOpen(false);
    document.addEventListener('pointerdown', close);
    document.addEventListener('keydown', esc);
    return () => {
      document.removeEventListener('pointerdown', close);
      document.removeEventListener('keydown', esc);
    };
  }, [open]);

  return (
    <div className="tmh-maptype" ref={ref}>
      <button
        type="button"
        className="tmh-ctrl"
        aria-label="Map type"
        aria-haspopup="menu"
        aria-expanded={open}
        onClick={() => setOpen((v) => !v)}
      >
        <Icon name="layers" />
      </button>
      {open ? (
        <div className="tmh-card tmh-maptype__menu" role="menu">
          {MAP_TYPES.map((t) => (
            <button
              key={t.id}
              type="button"
              role="menuitemradio"
              aria-checked={value === t.id}
              className="tmh-maptype__item"
              data-active={value === t.id || undefined}
              onClick={() => {
                onChange(t.id);
                setOpen(false);
              }}
            >
              {t.label}
            </button>
          ))}
        </div>
      ) : null}
    </div>
  );
}
