import { useEffect, useId, useRef, useState } from 'react';
import { AUTOCOMPLETE_DEBOUNCE_MS, AUTOCOMPLETE_MIN_CHARS } from '@takemyhelp/map-config';
import type { LatLng, PlaceSuggestion, SelectedPlace } from '@takemyhelp/map-types';
import { Icon } from '../../components/Icon';
import { Spinner } from '../../components/ui';
import { useDebouncedValue } from '../../hooks/useDebouncedValue';
import type { PlacesService } from '@takemyhelp/places-engine';

/** The slice of the places service the search box needs. */
export type SearchPlaces = Pick<PlacesService, 'suggest' | 'resolve'>;

interface Props {
  places: SearchPlaces | null;
  recent: SelectedPlace[];
  /** Text shown when not editing, usually the selected address. */
  displayValue?: string | undefined;
  placeholder?: string;
  ariaLabel: string;
  variant?: 'floating' | 'field';
  bias?: LatLng | undefined;
  onSelect: (place: SelectedPlace) => void;
  onClear?: () => void;
  onUseCurrent?: () => void;
  onClearRecent?: () => void;
  onError?: (message: string) => void;
  autoFocus?: boolean;
  /** Fallback when Enter is pressed with no suggestion (forward geocoding). */
  onSubmitText?: (text: string) => Promise<SelectedPlace>;
}

type Option =
  | { kind: 'current' }
  | { kind: 'recent'; place: SelectedPlace }
  | { kind: 'suggestion'; suggestion: PlaceSuggestion };

export function SearchBar({
  places,
  recent,
  displayValue,
  placeholder = 'Search address, landmark or area',
  ariaLabel,
  variant = 'floating',
  bias,
  onSelect,
  onClear,
  onUseCurrent,
  onClearRecent,
  onError,
  autoFocus,
  onSubmitText,
}: Props) {
  const [query, setQuery] = useState(displayValue ?? '');
  const [open, setOpen] = useState(false);
  const [active, setActive] = useState(-1);
  const [suggestions, setSuggestions] = useState<PlaceSuggestion[]>([]);
  const [loading, setLoading] = useState(false);
  const [failed, setFailed] = useState<string | null>(null);
  const [resolving, setResolving] = useState(false);
  const listId = useId();
  const wrapRef = useRef<HTMLDivElement>(null);
  const editing = useRef(false);

  useEffect(() => {
    if (!editing.current) setQuery(displayValue ?? '');
  }, [displayValue]);

  const debounced = useDebouncedValue(query.trim(), AUTOCOMPLETE_DEBOUNCE_MS);
  const searching = editing.current && debounced.length >= AUTOCOMPLETE_MIN_CHARS;

  useEffect(() => {
    if (!places || !searching) {
      setSuggestions([]);
      setLoading(false);
      return;
    }
    let cancelled = false;
    setLoading(true);
    setFailed(null);
    places
      .suggest(debounced, bias)
      .then((items) => !cancelled && setSuggestions(items))
      .catch((e: Error) => {
        if (cancelled) return;
        setSuggestions([]);
        setFailed(e.message);
        onError?.(e.message);
      })
      .finally(() => !cancelled && setLoading(false));
    return () => {
      cancelled = true;
    };
  }, [places, debounced, searching, bias, onError]);

  useEffect(() => {
    if (!open) return;
    const close = (e: PointerEvent) => {
      if (!wrapRef.current?.contains(e.target as Node)) {
        setOpen(false);
        editing.current = false;
        setQuery(displayValue ?? '');
      }
    };
    document.addEventListener('pointerdown', close);
    return () => document.removeEventListener('pointerdown', close);
  }, [open, displayValue]);

  const showRecent = open && query.trim().length === 0;
  const options: Option[] = [];
  if (open) {
    if (onUseCurrent && query.trim().length === 0) options.push({ kind: 'current' });
    if (showRecent) recent.forEach((place) => options.push({ kind: 'recent', place }));
    else if (searching)
      suggestions.forEach((suggestion) => options.push({ kind: 'suggestion', suggestion }));
  }

  const finish = (place: SelectedPlace) => {
    editing.current = false;
    setOpen(false);
    setQuery(
      place.name && place.name !== place.address
        ? `${place.name}, ${place.address}`
        : place.address,
    );
    onSelect(place);
  };

  const choose = async (option: Option) => {
    if (option.kind === 'current') {
      editing.current = false;
      setOpen(false);
      onUseCurrent?.();
    } else if (option.kind === 'recent') {
      finish(option.place);
    } else if (places) {
      setResolving(true);
      try {
        finish(await places.resolve(option.suggestion));
      } catch (e) {
        const message = e instanceof Error ? e.message : 'Could not load this place';
        setFailed(message);
        onError?.(message);
      } finally {
        setResolving(false);
      }
    }
  };

  const onKeyDown = (e: React.KeyboardEvent) => {
    if (e.key === 'ArrowDown') {
      e.preventDefault();
      setOpen(true);
      setActive((i) => Math.min(options.length - 1, i + 1));
    } else if (e.key === 'ArrowUp') {
      e.preventDefault();
      setActive((i) => Math.max(0, i - 1));
    } else if (e.key === 'Enter') {
      const option = options[active] ?? (searching ? options[0] : undefined);
      if (option) {
        e.preventDefault();
        void choose(option);
      } else if (onSubmitText && query.trim().length >= 3 && !busy) {
        e.preventDefault();
        setResolving(true);
        setFailed(null);
        onSubmitText(query)
          .then(finish)
          .catch((err: Error) => {
            setFailed(err.message);
            onError?.(err.message);
          })
          .finally(() => setResolving(false));
      }
    } else if (e.key === 'Escape') {
      setOpen(false);
      editing.current = false;
    }
  };

  const busy = loading || resolving;
  const noResults = open && searching && !busy && !failed && suggestions.length === 0;

  return (
    <div className={`tmh-search tmh-search--${variant}`} ref={wrapRef}>
      <div className="tmh-search__box">
        <span className="tmh-search__lead">
          <Icon name="search" size={19} />
        </span>
        <input
          type="text"
          role="combobox"
          aria-label={ariaLabel}
          aria-expanded={open && options.length > 0}
          aria-controls={listId}
          aria-autocomplete="list"
          aria-activedescendant={active >= 0 ? `${listId}-${active}` : undefined}
          autoComplete="off"
          spellCheck={false}
          autoFocus={autoFocus}
          placeholder={placeholder}
          value={query}
          disabled={!places}
          onFocus={() => setOpen(true)}
          onChange={(e) => {
            editing.current = true;
            setQuery(e.target.value);
            setActive(-1);
            setOpen(true);
          }}
          onKeyDown={onKeyDown}
        />
        {busy ? <Spinner small /> : null}
        {query && !busy ? (
          <button
            type="button"
            className="tmh-icon-btn"
            aria-label="Clear search"
            onClick={() => {
              editing.current = false;
              setQuery('');
              setSuggestions([]);
              setFailed(null);
              onClear?.();
            }}
          >
            <Icon name="close" size={18} />
          </button>
        ) : null}
      </div>

      {open && (options.length > 0 || failed || noResults) ? (
        <div className="tmh-card tmh-search__menu">
          <ul id={listId} role="listbox" className="tmh-list">
            {options.map((option, i) => (
              <li
                key={
                  option.kind === 'current'
                    ? 'current'
                    : option.kind === 'recent'
                      ? `r-${option.place.address}`
                      : option.suggestion.placeId
                }
                id={`${listId}-${i}`}
                role="option"
                aria-selected={i === active}
                data-active={i === active || undefined}
                className="tmh-option"
                onPointerDown={(e) => e.preventDefault()}
                onClick={() => void choose(option)}
                onMouseEnter={() => setActive(i)}
              >
                <span className="tmh-option__icon">
                  <Icon
                    name={
                      option.kind === 'current'
                        ? 'locate'
                        : option.kind === 'recent'
                          ? 'clock'
                          : 'pin'
                    }
                    size={17}
                  />
                </span>
                <span className="tmh-option__text">
                  {option.kind === 'current' ? (
                    <strong>Use my current location</strong>
                  ) : option.kind === 'recent' ? (
                    <>
                      <strong>{option.place.name ?? option.place.address}</strong>
                      {option.place.name ? <small>{option.place.address}</small> : null}
                    </>
                  ) : (
                    <>
                      <strong>{option.suggestion.primaryText}</strong>
                      <small>{option.suggestion.secondaryText}</small>
                    </>
                  )}
                </span>
              </li>
            ))}
          </ul>
          {showRecent && recent.length > 0 && onClearRecent ? (
            <button
              type="button"
              className="tmh-link"
              onPointerDown={(e) => e.preventDefault()}
              onClick={onClearRecent}
            >
              Clear recent searches
            </button>
          ) : null}
          {failed ? <p className="tmh-menu-note tmh-menu-note--error">{failed}</p> : null}
          {noResults ? (
            <p className="tmh-menu-note">No places found. Try a nearby landmark or area.</p>
          ) : null}
        </div>
      ) : null}
    </div>
  );
}
