import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/connectivity/connectivity_service.dart';
import 'package:war2aty/features/capture/domain/entities/capture_source.dart';
import 'package:war2aty/features/capture/domain/usecases/check_capture_readiness.dart';
import 'package:war2aty/features/capture/presentation/cubit/capture_gate_cubit.dart';
import 'package:war2aty/features/capture/presentation/cubit/capture_gate_state.dart';

import '../../support/fakes.dart';

final class _PausableConnectivity implements ConnectivityService {
  final Completer<bool> _completer = Completer();
  int callCount = 0;

  void complete(bool value) => _completer.complete(value);

  @override
  Future<bool> hasConnectivity() {
    callCount++;
    return _completer.future;
  }
}

CaptureGateCubit _cubitWith({
  bool connected = true,
  bool? explainEnabled = true,
}) => CaptureGateCubit(
  checkCaptureReadiness: CheckCaptureReadiness(
    FakeConnectivityService(connected: connected),
    FakeUsageRepository()..lastKnownExplainEnabled = explainEnabled,
  ),
);

void main() {
  group('CaptureGateCubit', () {
    test('starts idle', () {
      expect(_cubitWith().state, isA<CaptureGateIdle>());
    });

    test(
      'emits open with the camera source when connectivity is up and service is on',
      () async {
        final cubit = _cubitWith();
        await cubit.check(CaptureSource.camera);
        expect(cubit.state, const CaptureGateOpen(CaptureSource.camera));
      },
    );

    test('carries the gallery source through to the open state', () async {
      final cubit = _cubitWith();
      await cubit.check(CaptureSource.gallery);
      expect(cubit.state, const CaptureGateOpen(CaptureSource.gallery));
    });

    for (final source in CaptureSource.values) {
      test('opens the ${source.name} again after it was opened once', () async {
        final cubit = _cubitWith();
        final opened = <CaptureGateState>[];
        final subscription = cubit.stream
            .where((state) => state is CaptureGateOpen)
            .listen(opened.add);

        await cubit.check(source);
        await cubit.check(source);
        await pumpEventQueue();

        expect(opened, [CaptureGateOpen(source), CaptureGateOpen(source)]);
        await subscription.cancel();
      });
    }

    test('says offline again when the second try is offline too', () async {
      final cubit = _cubitWith(connected: false);
      final offline = <CaptureGateState>[];
      final subscription = cubit.stream
          .where((state) => state is CaptureGateOffline)
          .listen(offline.add);

      await cubit.check(CaptureSource.camera);
      await cubit.check(CaptureSource.camera);
      await pumpEventQueue();

      expect(offline, hasLength(2));
      await subscription.cancel();
    });

    test('emits offline when connectivity is down', () async {
      final cubit = _cubitWith(connected: false);
      await cubit.check(CaptureSource.camera);
      expect(cubit.state, const CaptureGateOffline(CaptureSource.camera));
    });

    test('emits serviceOff when explain_enabled is known false', () async {
      final cubit = _cubitWith(explainEnabled: false);
      await cubit.check(CaptureSource.gallery);
      expect(cubit.state, const CaptureGateServiceOff(CaptureSource.gallery));
    });

    test(
      'busy guard: a concurrent check is ignored and starts only one readiness call',
      () async {
        final slow = _PausableConnectivity();
        final cubit = CaptureGateCubit(
          checkCaptureReadiness: CheckCaptureReadiness(
            slow,
            FakeUsageRepository()..lastKnownExplainEnabled = true,
          ),
        );

        final first = cubit.check(CaptureSource.camera);
        final second = cubit.check(CaptureSource.gallery);
        slow.complete(true);
        await first;
        await second;

        expect(cubit.state, const CaptureGateOpen(CaptureSource.camera));
        expect(slow.callCount, 1);
      },
    );

    test(
      'no crash and no emit when the cubit is closed before the check completes',
      () async {
        final slow = _PausableConnectivity();
        final cubit = CaptureGateCubit(
          checkCaptureReadiness: CheckCaptureReadiness(
            slow,
            FakeUsageRepository()..lastKnownExplainEnabled = true,
          ),
        );

        final future = cubit.check(CaptureSource.camera);
        await cubit.close();
        slow.complete(true);
        await future;
      },
    );
  });
}
