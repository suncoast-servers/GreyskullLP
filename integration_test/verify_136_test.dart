import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greyskull_lp/main.dart' as app;
import 'package:greyskull_lp/models/training_state.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Simulator UI check for the Ladder Accessory Style setting (#136).
///
/// Run with:
/// flutter drive --driver=test_driver/integration_test.dart \
///   --target=integration_test/verify_136_test.dart -d <iphone>
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> settle(WidgetTester tester, [int ms = 600]) async {
    await tester.pump();
    await tester.pump(Duration(milliseconds: ms));
    await tester.pumpAndSettle();
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await settle(tester);
    await binding.takeScreenshot(name);
  }

  Future<void> scrollTo(WidgetTester tester, Finder target,
      {double delta = 260}) async {
    await tester.scrollUntilVisible(
      target,
      delta,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 40,
    );
    await settle(tester);
  }

  Future<void> dismissTutorials(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      final skip = find.text('Skip');
      if (skip.evaluate().isEmpty) return;
      await tester.tap(skip.first);
      await settle(tester);
    }
  }

  testWidgets('ladder accessory can be straight sets or a ladder (#136)',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    app.main();
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await dismissTutorials(tester);

    // Settings > Accessories > Ladder Accessory Style.
    await tester.tap(find.byTooltip('Settings'));
    await settle(tester);
    await dismissTutorials(tester);
    await scrollTo(tester, find.text('Accessories'));
    await tester.tap(find.text('Accessories'));
    await settle(tester);
    await dismissTutorials(tester);

    await scrollTo(tester, find.text('Ladder Accessory Style'));
    await shot(tester, '136d_ladder_style_settings');

    final dipsSwitch = find.widgetWithText(SwitchListTile, 'Dips');
    expect(dipsSwitch, findsOneWidget);
    await tester.tap(dipsSwitch);
    await settle(tester);
    expect(trainingState.isLadderStyleAccessory('Dips'), isTrue);
    await shot(tester, '136e_dips_set_to_ladder');

    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Saved'), findsOneWidget);
    await tester.pageBack();
    await settle(tester);
    await tester.pageBack();
    await settle(tester);

    // Workout > Ladder Method: Dips now logs ascending rungs.
    await tester.tap(find.text('WORKOUT'));
    await settle(tester);
    await dismissTutorials(tester);
    final startTraining = find.text('Start Training');
    if (startTraining.evaluate().isNotEmpty) {
      await tester.tap(startTraining);
      await settle(tester);
    }
    trainingState.setProgramLevel(ProgramLevel.gladiator);
    trainingState.setActiveDailyMethod(DailyMethod.ladder);
    await settle(tester);
    await tester.tap(find.text('Ladder Method'));
    await settle(tester);
    await dismissTutorials(tester);

    await scrollTo(tester, find.text('Dips ladder: next rung 1'));
    expect(find.text('Log Rung 1'), findsOneWidget);
    await shot(tester, '136f_ladder_accessory_next_rung');

    await tester.tap(find.text('Log Rung 1'));
    await settle(tester);
    expect(find.text('Dips ladder: next rung 2'), findsOneWidget);
    expect(trainingState.methodAccessoryTotal(DailyMethod.ladder, 'Dips'), 1);
    await shot(tester, '136g_ladder_accessory_rung_logged');

    await tester.tap(find.text('Clear All').first);
    await settle(tester);
    expect(find.text('Dips ladder: next rung 1'), findsOneWidget);
    await shot(tester, '136h_ladder_accessory_clear_resets');
  });
}
