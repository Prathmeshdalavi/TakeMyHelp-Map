import 'package:customer_app/core/errors/app_exception.dart';
import 'package:customer_app/core/location/location_service.dart';
import 'package:customer_app/core/maps/maps_host.dart';
import 'package:customer_app/core/network/backend.dart';
import 'package:customer_app/features/account/data/address_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:takemyhelp_maps/takemyhelp_maps.dart';

class FakeBackend implements Backend {
  final calls = <(String, Map<String, dynamic>?)>[];
  Object? fail;

  @override
  Future<Object?> get(String path, {Map<String, dynamic>? query}) async {
    calls.add((path, query));
    if (fail != null) throw fail!;
    return {'serviceable': true};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('the map must not use ${invocation.memberName}');
}

void main() {
  // Compiling this file is the check: it imports the app's address store and the package together.
  test('the package names do not collide with the app address store', () {
    expect(<Type>[AddressState, MapsAddressState], hasLength(2));
    expect(AddressState, isNot(MapsAddressState));
  });

  test(
    'the app host API serves the package and keeps its allow-list',
    () async {
      final backend = FakeBackend();
      final container = ProviderContainer(
        overrides: [backendProvider.overrideWithValue(backend)],
      );
      addTearDown(container.dispose);
      final host = container.read(mapsHostApiProvider)!;
      expect(isMapsContractCompatible, isTrue);
      expect(
        await ServiceabilityClient(host).isServiceable(const LatLng(19, 72)),
        isTrue,
      );
      await expectLater(
        host.get('/customers/me/addresses'),
        throwsA(isA<MapsApiException>()),
      );
      backend.fail = const AppException('NETWORK', 'offline');
      await expectLater(
        ServiceabilityClient(host).isServiceable(const LatLng(19, 72)),
        throwsA(
          isA<MapsApiException>().having((e) => e.code, 'code', 'NETWORK'),
        ),
      );
      expect(backend.calls.map((c) => c.$1), everyElement('/zones/check'));
    },
  );

  testWidgets('the picker works inside the app with its location provider', (
    tester,
  ) async {
    final backend = FakeBackend();
    final chosen = <LatLng>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          backendProvider.overrideWithValue(backend),
          currentLocationProvider.overrideWithValue(
            () async => (latitude: 19.05, longitude: 72.84),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TmhLocationPicker(
                host: ref.watch(mapsHostApiProvider)!,
                onChanged: chosen.add,
                locate: () async {
                  final at = await ref.read(currentLocationProvider)();
                  return LatLng(at.latitude, at.longitude);
                },
                surfaceBuilder: (_, config) => const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Use my current location'));
    await tester.pump();
    await tester.pump();
    expect(chosen, [const LatLng(19.05, 72.84)]);
    expect(find.text('We serve this location'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
