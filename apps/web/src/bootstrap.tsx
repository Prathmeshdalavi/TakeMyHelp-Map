import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { DevHost } from './dev/DevHost';

const container = document.getElementById('root');
if (!container) throw new Error('Root element #root not found');
createRoot(container).render(
  <StrictMode>
    <DevHost />
  </StrictMode>,
);
