import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/widgets/user_activity_scope.dart';

void main() {
  late int activity;
  late int hidden;
  late int shown;

  setUp(() {
    activity = 0;
    hidden = 0;
    shown = 0;
  });

  Widget scope({required Widget child}) => MaterialApp(
    home: UserActivityScope(
      onActivity: () => activity++,
      onHidden: () => hidden++,
      onShown: () => shown++,
      child: child,
    ),
  );

  testWidgets('a touch anywhere reports activity, even on a button', (
    tester,
  ) async {
    var pressed = 0;
    await tester.pumpWidget(
      scope(
        child: Center(
          child: ElevatedButton(
            onPressed: () => pressed++,
            child: const Text('go'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('go'));
    await tester.tapAt(const Offset(5, 5));

    expect(activity, 2);
    expect(pressed, 1);
  });

  testWidgets('leaving and returning to the app are reported', (tester) async {
    await tester.pumpWidget(scope(child: const SizedBox.expand()));

    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    expect(hidden, 1);
    expect(shown, 0);

    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(shown, 1);
  });
}
