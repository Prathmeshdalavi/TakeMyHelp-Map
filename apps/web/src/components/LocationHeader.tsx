import type { ReactNode } from 'react';
import { useState } from 'react';
import { Icon } from './Icon';

/** Floating address chip. Tapping it switches to a search field supplied as `children`. */
export function LocationHeader({
  label,
  address,
  loading,
  children,
  onSearchingChange,
}: {
  label: string;
  address?: string | undefined;
  loading?: boolean;
  /** Rendered while searching (the SearchBar). */
  children: (close: () => void) => ReactNode;
  onSearchingChange?: (searching: boolean) => void;
}) {
  const [searching, setSearching] = useState(false);
  const set = (value: boolean) => {
    setSearching(value);
    onSearchingChange?.(value);
  };

  if (searching) {
    return (
      <div className="tmh-header tmh-header--search">
        <button
          type="button"
          className="tmh-ctrl tmh-ctrl--flat"
          aria-label="Back"
          onClick={() => set(false)}
        >
          <Icon name="arrowLeft" />
        </button>
        <div className="tmh-header__field">{children(() => set(false))}</div>
      </div>
    );
  }

  return (
    <button
      type="button"
      className="tmh-header tmh-chip"
      onClick={() => set(true)}
      aria-label="Change location"
    >
      <span className="tmh-chip__pin">
        <Icon name="pin" size={17} />
      </span>
      <span className="tmh-chip__text">
        <strong>
          {label}
          <Icon name="chevron" size={18} />
        </strong>
        <small>{loading ? 'Finding address…' : address || 'Choose where you need help'}</small>
      </span>
    </button>
  );
}
