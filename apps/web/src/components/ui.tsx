import {
  Component,
  useRef,
  useState,
  type ErrorInfo,
  type ReactNode,
  type PointerEvent,
} from 'react';
import { Icon } from './Icon';

export function LoadingOverlay({ label = 'Loading map…' }: { label?: string }) {
  return (
    <div className="tmh-overlay" role="status" aria-live="polite">
      <span className="tmh-spinner" aria-hidden="true" />
      <span className="tmh-overlay__label">{label}</span>
    </div>
  );
}

export function Spinner({ small }: { small?: boolean }) {
  return (
    <span className={small ? 'tmh-spinner tmh-spinner--sm' : 'tmh-spinner'} aria-hidden="true" />
  );
}

export function ErrorState({
  title,
  message,
  onRetry,
  retryLabel = 'Try again',
  compact,
}: {
  title: string;
  message?: string;
  onRetry?: () => void;
  retryLabel?: string;
  compact?: boolean;
}) {
  return (
    <div className={compact ? 'tmh-state tmh-state--compact' : 'tmh-state'} role="alert">
      <span className="tmh-state__icon tmh-state__icon--error">
        <Icon name="alert" size={22} />
      </span>
      <p className="tmh-state__title">{title}</p>
      {message ? <p className="tmh-state__text">{message}</p> : null}
      {onRetry ? (
        <button type="button" className="tmh-btn tmh-btn--ghost" onClick={onRetry}>
          {retryLabel}
        </button>
      ) : null}
    </div>
  );
}

export function EmptyState({
  title,
  message,
  action,
}: {
  title: string;
  message?: string;
  action?: ReactNode;
}) {
  return (
    <div className="tmh-state tmh-state--compact">
      <span className="tmh-state__icon">
        <Icon name="user" size={22} />
      </span>
      <p className="tmh-state__title">{title}</p>
      {message ? <p className="tmh-state__text">{message}</p> : null}
      {action}
    </div>
  );
}

interface BoundaryState {
  error: Error | null;
}
export class MapsErrorBoundary extends Component<{ children: ReactNode }, BoundaryState> {
  override state: BoundaryState = { error: null };
  static getDerivedStateFromError(error: Error): BoundaryState {
    return { error };
  }
  override componentDidCatch(error: Error, info: ErrorInfo) {
    console.error('[takemyhelp-maps] render error', error, info.componentStack);
  }
  override render() {
    if (this.state.error) {
      return (
        <ErrorState
          title="The map ran into a problem"
          message="Please reload this section and try again."
          onRetry={() => this.setState({ error: null })}
        />
      );
    }
    return this.props.children;
  }
}

export type SheetSnap = 'peek' | 'half' | 'full';
const ORDER: SheetSnap[] = ['peek', 'half', 'full'];

/** Side panel on wide screens, draggable bottom sheet on small ones. */
export function ResponsiveBottomSheet({
  isMobile,
  snap,
  onSnapChange,
  label,
  collapsed = false,
  onCollapsedChange,
  children,
}: {
  isMobile: boolean;
  snap: SheetSnap;
  onSnapChange: (snap: SheetSnap) => void;
  label: string;
  /** Desktop only: hides the side panel, leaving a small reopen button. */
  collapsed?: boolean;
  onCollapsedChange?: (collapsed: boolean) => void;
  children: ReactNode;
}) {
  const startY = useRef<number | null>(null);
  const [dragging, setDragging] = useState(false);

  if (!isMobile) {
    if (collapsed) {
      return (
        <button
          type="button"
          className="tmh-ctrl tmh-panel-open"
          aria-label="Show panel"
          onClick={() => onCollapsedChange?.(false)}
        >
          <Icon name="chevron" style={{ transform: 'rotate(-90deg)' }} />
        </button>
      );
    }
    return (
      <section className="tmh-card tmh-panel" aria-label={label}>
        {onCollapsedChange ? (
          <button
            type="button"
            className="tmh-panel-collapse"
            aria-label="Hide panel"
            onClick={() => onCollapsedChange(true)}
          >
            <Icon name="chevron" size={18} style={{ transform: 'rotate(90deg)' }} />
          </button>
        ) : null}
        {children}
      </section>
    );
  }

  const index = ORDER.indexOf(snap);
  const move = (dir: number) => {
    const next = ORDER[Math.min(ORDER.length - 1, Math.max(0, index + dir))];
    if (next) onSnapChange(next);
  };
  const onDown = (e: PointerEvent<HTMLButtonElement>) => {
    startY.current = e.clientY;
    setDragging(true);
    e.currentTarget.setPointerCapture(e.pointerId);
  };
  const onUp = (e: PointerEvent<HTMLButtonElement>) => {
    const start = startY.current;
    startY.current = null;
    setDragging(false);
    if (start === null) return;
    const delta = e.clientY - start;
    if (delta < -36) move(1);
    else if (delta > 36) move(-1);
    else move(index === ORDER.length - 1 ? -2 : 1);
  };

  return (
    <section
      className="tmh-sheet"
      data-snap={snap}
      data-dragging={dragging || undefined}
      aria-label={label}
    >
      <button
        type="button"
        className="tmh-sheet__handle"
        aria-label={snap === 'full' ? 'Collapse panel' : 'Expand panel'}
        onPointerDown={onDown}
        onPointerUp={onUp}
        onPointerCancel={() => setDragging(false)}
      >
        <span />
      </button>
      <div className="tmh-sheet__body">{children}</div>
    </section>
  );
}
