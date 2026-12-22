import type { LatLng, RouteOption, TravelMode } from '@takemyhelp/map-types';
import { decodePolyline, isValidLatLng, parseDurationSeconds } from '@takemyhelp/geo-utils';
import { MapsError } from '@takemyhelp/map-utils';

const ENDPOINT = 'https://routes.googleapis.com/directions/v2:computeRoutes';
const FIELD_MASK = [
  'routes.duration',
  'routes.distanceMeters',
  'routes.description',
  'routes.polyline.encodedPolyline',
  'routes.legs.steps.distanceMeters',
  'routes.legs.steps.navigationInstruction.instructions',
].join(',');

interface RoutesResponse {
  routes?: Array<{
    duration?: string;
    distanceMeters?: number;
    description?: string;
    polyline?: { encodedPolyline?: string };
    legs?: Array<{
      steps?: Array<{ distanceMeters?: number; navigationInstruction?: { instructions?: string } }>;
    }>;
  }>;
  error?: { message?: string };
}

export interface RoutesRequest {
  origin: LatLng;
  destination: LatLng;
  mode: TravelMode;
  apiKey: string;
  language?: string;
  signal?: AbortSignal;
  fetchImpl?: typeof fetch;
}

const wp = (p: LatLng) => ({ location: { latLng: { latitude: p.lat, longitude: p.lng } } });

export function parseRoutesResponse(body: RoutesResponse): RouteOption[] {
  return (body.routes ?? []).flatMap((route, index) => {
    const encoded = route.polyline?.encodedPolyline;
    if (!encoded) return [];
    return [
      {
        id: `route-${index}`,
        label: index === 0 ? 'Fastest route' : `Alternative ${index}`,
        distanceMeters: route.distanceMeters ?? 0,
        durationSeconds: parseDurationSeconds(route.duration),
        path: decodePolyline(encoded),
        steps: (route.legs ?? []).flatMap((leg) =>
          (leg.steps ?? []).flatMap((step) => {
            const instruction = step.navigationInstruction?.instructions;
            return instruction ? [{ instruction, distanceMeters: step.distanceMeters ?? 0 }] : [];
          }),
        ),
        ...(route.description ? { summary: route.description } : {}),
      },
    ];
  });
}

export async function computeRoutes(req: RoutesRequest): Promise<RouteOption[]> {
  if (!req.apiKey) throw new MapsError('missing-key', 'Google Maps API key is missing');
  if (!isValidLatLng(req.origin) || !isValidLatLng(req.destination)) {
    throw new MapsError('invalid-coordinates', 'Invalid origin or destination');
  }
  const traffic = req.mode === 'DRIVE' || req.mode === 'TWO_WHEELER';
  const doFetch = req.fetchImpl ?? ((...a: Parameters<typeof fetch>) => fetch(...a));

  let response: Response;
  try {
    response = await doFetch(ENDPOINT, {
      method: 'POST',
      signal: req.signal ?? null,
      headers: {
        'Content-Type': 'application/json',
        'X-Goog-Api-Key': req.apiKey,
        'X-Goog-FieldMask': FIELD_MASK,
      },
      body: JSON.stringify({
        origin: wp(req.origin),
        destination: wp(req.destination),
        travelMode: req.mode,
        computeAlternativeRoutes: req.mode !== 'TWO_WHEELER',
        units: 'METRIC',
        languageCode: req.language ?? 'en',
        ...(traffic ? { routingPreference: 'TRAFFIC_AWARE' } : {}),
      }),
    });
  } catch {
    throw new MapsError('network', 'Could not reach the routing service');
  }

  const body = (await response.json().catch(() => ({}))) as RoutesResponse;
  if (!response.ok)
    throw new MapsError('routes', body.error?.message ?? `Routing failed (${response.status})`);
  const routes = parseRoutesResponse(body);
  if (routes.length === 0) throw new MapsError('routes', 'No route found for this travel mode');
  return routes;
}
