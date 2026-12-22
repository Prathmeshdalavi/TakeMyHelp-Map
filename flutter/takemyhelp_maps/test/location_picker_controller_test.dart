import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:takemyhelp_maps/takemyhelp_maps.dart';

import 'fakes.dart';

const one = LatLng(19, 72);
const two = LatLng(18, 73);

void main() {
  test('goes from checking to served or not served', () async {
    final answer = Completer<Object?>();
    final state = LocationPickerController(
      host: FakeHost((_) => answer.future),
    );
    final done = state.select(one);
    expect(state.service, ServiceState.checking);
    answer.complete({'serviceable': false});
    await done;
    expect(state.service, ServiceState.notServed);
    expect(state.value, one);
  });

  test('ignores invalid and repeated points', () async {
    final host = FakeHost();
    final state = LocationPickerController(host: host);
    expect(await state.select(const LatLng(0, 0)), isFalse);
    expect(await state.select(one), isTrue);
    expect(await state.select(one), isFalse);
    expect(host.calls, hasLength(1));
  });

  test('a late answer for an earlier point is dropped', () async {
    final first = Completer<Object?>();
    final state = LocationPickerController(
      host: FakeHost(
        (at) => at == one ? first.future : Future.value({'serviceable': false}),
      ),
    );
    final slow = state.select(one);
    await state.select(two);
    first.complete({'serviceable': true});
    await slow;
    expect(state.value, two);
    expect(state.service, ServiceState.notServed);
  });

  test('reports a failed check and can try again', () async {
    var fail = true;
    final errors = <MapsApiException>[];
    final state = LocationPickerController(
      host: FakeHost((_) async {
        if (fail) throw const MapsApiException(0, 'NETWORK', 'offline');
        return {'serviceable': true};
      }),
      onError: errors.add,
    );
    await state.select(one);
    expect(state.service, ServiceState.failed);
    expect(errors.single.code, 'NETWORK');
    fail = false;
    await state.retry();
    expect(state.service, ServiceState.served);
  });

  test('resolves an address only when the app gives a way to', () async {
    final without = LocationPickerController(host: FakeHost());
    await without.select(one);
    expect(without.addressState, MapsAddressState.none);

    final found = LocationPickerController(
      host: FakeHost(),
      addressResolver: (_) async => 'Andheri West',
    );
    await found.select(one);
    expect(found.address, 'Andheri West');
    expect(found.addressState, MapsAddressState.resolved);

    final broken = LocationPickerController(
      host: FakeHost(),
      addressResolver: (_) async => throw Exception('down'),
    );
    await broken.select(one);
    expect(broken.addressState, MapsAddressState.unavailable);
    expect(broken.service, ServiceState.served);
  });

  test('permission refusal keeps the value and explains', () async {
    final state = LocationPickerController(
      host: FakeHost(),
      locate: () async => throw const LocationException(
        LocationFailure.denied,
        'Location permission was not given.',
      ),
    );
    expect(await state.useCurrentLocation(), isNull);
    expect(state.problem!.failure, LocationFailure.denied);
    expect(state.value, isNull);
    expect(state.locating, isFalse);
  });

  test('a point chosen while locating wins over the late position', () async {
    final position = Completer<LatLng>();
    final state = LocationPickerController(
      host: FakeHost(),
      locate: () => position.future,
    );
    final locating = state.useCurrentLocation();
    expect(state.locating, isTrue);
    await state.select(two);
    position.complete(one);
    expect(await locating, isNull);
    expect(state.value, two);
    expect(state.locating, isFalse);
  });

  test('answers arriving after dispose are ignored', () async {
    final answer = Completer<Object?>();
    final state = LocationPickerController(
      host: FakeHost((_) => answer.future),
    );
    final done = state.select(one);
    state.dispose();
    answer.complete({'serviceable': true});
    await expectLater(done, completes);
  });

  group('concurrency', () {
    test(
      'the position is returned without waiting for a hung server',
      () async {
        final state = LocationPickerController(
          host: FakeHost((_) => Completer<Object?>().future),
          locate: () async => one,
        );
        expect(await state.useCurrentLocation(), one);
        expect(state.locating, isFalse);
        expect(state.service, ServiceState.checking);
        unawaited(state.select(two));
        expect(state.value, two);
      },
    );

    test('out-of-order answers never replace the newest selection', () async {
      final answers = {one: Completer<Object?>(), two: Completer<Object?>()};
      final addresses = {one: Completer<String?>(), two: Completer<String?>()};
      final state = LocationPickerController(
        host: FakeHost((at) => answers[at]!.future),
        addressResolver: (at) => addresses[at]!.future,
      );
      final older = state.select(one);
      final newer = state.select(two);
      answers[two]!.complete({'serviceable': false});
      addresses[two]!.complete('Two');
      await newer;
      answers[one]!.complete({'serviceable': true});
      addresses[one]!.complete('One');
      await older;
      expect(state.value, two);
      expect(state.service, ServiceState.notServed);
      expect(state.address, 'Two');
    });

    test(
      'a newer choice frees the button and discards the old reading',
      () async {
        final readings = [Completer<LatLng>(), Completer<LatLng>()];
        var next = 0;
        final state = LocationPickerController(
          host: FakeHost(),
          locate: () => readings[next++].future,
        );
        final old = state.useCurrentLocation();
        await state.select(two);
        expect(state.locating, isFalse);
        final current = state.useCurrentLocation();
        readings[0].completeError(Exception('late failure'));
        expect(await old, isNull);
        expect(state.problem, isNull);
        expect(state.locating, isTrue);
        readings[1].complete(one);
        expect(await current, one);
        expect(state.value, one);
      },
    );

    test('a reset or a cancel also discards a running reading', () async {
      for (final stop in <void Function(LocationPickerController)>[
        (s) => s.clear(),
        (s) => s.cancelLocationRequest(),
      ]) {
        final reading = Completer<LatLng>();
        final state = LocationPickerController(
          host: FakeHost(),
          locate: () => reading.future,
        );
        final pending = state.useCurrentLocation();
        stop(state);
        expect(state.locating, isFalse);
        reading.complete(one);
        expect(await pending, isNull);
        expect(state.value, isNull);
      }
    });

    test(
      'retrying the service check keeps the address still being found',
      () async {
        final address = Completer<String?>();
        var fail = true;
        final state = LocationPickerController(
          host: FakeHost((_) async {
            if (fail) throw const MapsApiException(0, 'NETWORK', 'offline');
            return {'serviceable': true};
          }),
          addressResolver: (_) => address.future,
        );
        final selected = state.select(one);
        await Future<void>.delayed(Duration.zero);
        fail = false;
        await state.retry();
        address.complete('Andheri');
        await selected;
        expect(state.address, 'Andheri');
        expect(state.service, ServiceState.served);
      },
    );
  });
}
