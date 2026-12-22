import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { useState } from 'react';
import { describe, expect, it } from 'vitest';
import { ContextBar } from '../features/place/ContextBar';
import { ResponsiveBottomSheet } from './ui';

function Harness({ mobile }: { mobile: boolean }) {
  const [collapsed, setCollapsed] = useState(false);
  return (
    <ResponsiveBottomSheet
      isMobile={mobile}
      snap="half"
      onSnapChange={() => undefined}
      label="Panel"
      collapsed={collapsed}
      onCollapsedChange={setCollapsed}
    >
      <p>content</p>
    </ResponsiveBottomSheet>
  );
}

describe('ResponsiveBottomSheet', () => {
  it('desktop panel can be collapsed and reopened', async () => {
    render(<Harness mobile={false} />);
    await userEvent.click(screen.getByRole('button', { name: 'Hide panel' }));
    expect(screen.queryByText('content')).not.toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: 'Show panel' }));
    expect(screen.getByText('content')).toBeInTheDocument();
  });
  it('mobile renders a sheet with a drag handle and no collapse button', () => {
    render(<Harness mobile />);
    expect(screen.getByRole('button', { name: 'Expand panel' })).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Hide panel' })).not.toBeInTheDocument();
  });
});

describe('ContextBar', () => {
  const place = {
    address: '12 Main Rd, Mumbai',
    location: { lat: 19.1, lng: 72.9 },
    source: 'search' as const,
  };
  it('shows the selected place with coordinates', () => {
    render(<ContextBar place={place} collapsed={false} />);
    expect(screen.getByText('12 Main Rd')).toBeInTheDocument();
    expect(screen.getByText('19.10000, 72.90000')).toBeInTheDocument();
  });
  it('shows route distance and ETA when a route is active', () => {
    const route = {
      id: 'r',
      label: 'Fastest',
      distanceMeters: 4200,
      durationSeconds: 780,
      path: [],
      steps: [],
    };
    render(<ContextBar place={null} route={route} routeLabel="To Office" collapsed={false} />);
    expect(screen.getByText('13 min · 4.2 km')).toBeInTheDocument();
    expect(screen.getByText('To Office')).toBeInTheDocument();
  });
  it('renders nothing without a place or route', () => {
    const { container } = render(<ContextBar place={null} collapsed={false} />);
    expect(container).toBeEmptyDOMElement();
  });
});
