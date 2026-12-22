import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it } from 'vitest';
import { LocationHeader } from './LocationHeader';

describe('LocationHeader', () => {
  it('toggles between the address chip and the search field', async () => {
    render(
      <LocationHeader label="Home" address="12 Main Rd">
        {() => <input aria-label="search" />}
      </LocationHeader>,
    );
    expect(screen.getByText('12 Main Rd')).toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: 'Change location' }));
    expect(screen.getByLabelText('search')).toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: 'Back' }));
    expect(screen.getByText('12 Main Rd')).toBeInTheDocument();
  });

  it('shows a prompt when no address is selected yet', () => {
    render(<LocationHeader label="Set location">{() => null}</LocationHeader>);
    expect(screen.getByText('Choose where you need help')).toBeInTheDocument();
  });
});
