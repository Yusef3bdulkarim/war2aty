import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/legal/presentation/legal_links_cubit.dart';
import 'package:war2aty/core/legal/system_legal_link_repository.dart';
import 'package:war2aty/core/legal/usecases/open_legal_link.dart';
import 'package:war2aty/core/localization/app_localizations.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/features/bootstrap/presentation/cubit/app_update_cubit.dart';
import 'package:war2aty/features/bootstrap/presentation/screens/launch_screen.dart';
import 'package:war2aty/features/bootstrap/presentation/screens/update_required_screen.dart';

import '../../support/app_update.dart';
import '../../support/fakes.dart';
import '../../support/pump_app.dart';
import '../../support/ui_audit.dart';

void main() {
  const ar = ArStrings();

  Future<FakeFixedLinePlayer> pumpPage(
    WidgetTester tester, {
    Locale locale = AppLocalizations.arabic,
    TextScaler? textScaler,
    bool settle = true,
  }) async {
    final usage = FakeUsageRepository();
    final player = FakeFixedLinePlayer();
    final update = appUpdateCubit(usage: usage, player: player);
    final links = LegalLinksCubit(
      openLegalLink: OpenLegalLink(
        SystemLegalLinkRepository(FakeExternalLinkService()),
      ),
    );
    addTearDown(usage.dispose);
    addTearDown(update.close);
    addTearDown(links.close);
    await pumpApp(
      tester,
      MultiBlocProvider(
        providers: [
          BlocProvider<AppUpdateCubit>.value(value: update),
          BlocProvider<LegalLinksCubit>.value(value: links),
        ],
        child: const UpdateRequiredScreen(),
      ),
      locale: locale,
      textScaler: textScaler,
      settle: settle,
    );
    return player;
  }

  auditScreenLayout(
    'UpdateRequiredScreen',
    (tester, locale, scaler) =>
        pumpPage(tester, locale: locale, textScaler: scaler),
  );

  testWidgets('begins with the mark exactly where the splash left it', (
    tester,
  ) async {
    setAuditSurface(tester, const Size(360, 800));
    await pumpPage(tester, settle: false);

    final mark = tester.getRect(find.byType(Image));

    expect(mark.center.dx, closeTo(180, 0.5));
    expect(mark.center.dy, closeTo(400, 0.5));
    expect(mark.width, closeTo(kSplashMarkSize, 0.5));
    await tester.pumpAndSettle();
  });

  testWidgets('without motion the words are there from the first frame', (
    tester,
  ) async {
    reduceMotion(tester);
    await pumpPage(tester, settle: false);

    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.text(ar.updateRequiredTitle),
            matching: find.byType(FadeTransition),
          )
          .first,
    );

    expect(fade.opacity.value, 1);
  });

  testWidgets('the title is announced as a header', (tester) async {
    await pumpPage(tester);

    expect(
      tester.getSemantics(find.text(ar.updateRequiredTitle)),
      isSemantics(isHeader: true),
    );
  });

  testWidgets('leaving the page stops the line', (tester) async {
    final player = await pumpPage(tester);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    expect(player.playing, isNull);
  });
}
