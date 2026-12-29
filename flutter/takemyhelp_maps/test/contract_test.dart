import 'package:flutter_test/flutter_test.dart';
import 'package:takemyhelp_maps/takemyhelp_maps.dart';

import 'fakes.dart';

const customerPaths = ['/zones/check', '/customers/me/nearby-experts'];
const workerPaths = ['/zones/check'];

void main() {
  test('speaks the host contract version', () {
    expect(isMapsContractCompatible, isTrue);
    expect(takemyhelpMapsContractVersion, mapsContractVersion);
  });

  test('reads only /zones/check, which both apps allow', () async {
    for (final allowed in [customerPaths, workerPaths]) {
      final seen = <(String, Map<String, Object>?)>[];
      final host = AllowlistedMapsHostApi(
        allowedPaths: allowed,
        get: (path, query) async {
          seen.add((path, query));
          return {'serviceable': true};
        },
      );
      expect(
        await ServiceabilityClient(host)
            .isServiceable(const LatLng(19.1, 72.9)),
        isTrue,
      );
      expect(seen.single.$1, '/zones/check');
      expect(seen.single.$2, {'latitude': 19.1, 'longitude': 72.9});
    }
  });

  test(
    'passes on host errors and rejects an answer it does not know',
    () async {
      const at = LatLng(19, 72);
      const refused = MapsApiException(403, 'PATH_NOT_ALLOWED', 'no');
      await expectLater(
        ServiceabilityClient(FakeHost((_) async => throw refused))
            .isServiceable(at),
        throwsA(same(refused)),
      );
      for (final answer in <Object?>[
        null,
        'yes',
        {},
        {'serviceable': 'true'},
      ]) {
        await expectLater(
          ServiceabilityClient(FakeHost((_) async => answer)).isServiceable(at),
          throwsA(
            isA<MapsApiException>().having(
              (e) => e.code,
              'code',
              'UNEXPECTED_RESPONSE',
            ),
          ),
        );
      }
      await expectLater(
        ServiceabilityClient(FakeHost((_) async => throw StateError('token=x')))
            .isServiceable(at),
        throwsA(
          isA<MapsApiException>().having(
            (e) => e.message,
            'message',
            isNot(contains('token')),
          ),
        ),
      );
    },
  );
}
