import { MAPS_CONTRACT_VERSION } from './contract';

/** Exposed as `maps/manifest`. The host refuses a remote whose version differs from its own. */
export const contractVersion = MAPS_CONTRACT_VERSION;

export default { contractVersion };
