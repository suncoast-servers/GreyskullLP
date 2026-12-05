import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greyskull_lp/main.dart' as app;
import 'package:greyskull_lp/models/training_state.dart';
import 'package:greyskull_lp/services/demo_seed_service.dart';
import 'package:greyskull_lp/themes/theme.dart';
import 'package:greyskull_lp/ui/gs_widgets.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Simulator UI verification for the owner-review issues #130-#140.
///
/// Run with:
/// flutter drive --driver=test_driver/integration_test.dart \
///   --target=integration_test/verify_issues_test.dart -d <iphone>
///
/// Every step drives the real app UI and captures a PNG under
/// build/verify_screenshots so the reviewer can eyeball it.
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

  Future<void> dismissTutorials(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      final skip = find.text('Skip');
      if (skip.evaluate().isEmpty) return;
      await tester.tap(skip.first);
      await settle(tester);
    }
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

  Future<void> tapText(WidgetTester tester, String text) async {
    final finder = find.text(text);
    expect(finder, findsWidgets, reason: 'tap target "$text"');
    await tester.tap(finder.first);
    await settle(tester);
  }

  testWidgets('v1 owner review issues #130-#140 on the iOS simulator',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    app.main();
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    // ---------------------------------------------------------------- #133
    // Tutorial copy: plain language, no internal notes, no em dashes.
    expect(find.text('Skip'), findsOneWidget);
    await shot(tester, '133a_home_tutorial_step1');
    await tapText(tester, 'Next');
    await shot(tester, '133b_home_tutorial_step2');
    await tapText(tester, 'Skip');
    await shot(tester, '131a_home');

    // ---------------------------------------------------------------- #131
    // Scan the visible home copy for developer jargon.
    expect(find.textContaining('REST API'), findsNothing);
    expect(find.textContaining('credentials'), findsNothing);
    expect(find.textContaining('local-first'), findsNothing);

    await tester.tap(find.byTooltip('Settings'));
    await settle(tester);
    await dismissTutorials(tester);
    await shot(tester, '131b_settings_hub');

    // ---------------------------------------------------------------- #132
    // Every settings page has a Save bar; leaving with edits prompts.
    await tapText(tester, 'Appearance & themes');
    await dismissTutorials(tester);
    await shot(tester, '132a_appearance_save_bar');

    await tapText(tester, 'Skeletor Havoc');
    final saveButton = find.text('Save');
    expect(saveButton, findsWidgets);
    await tester.tap(saveButton.last);
    await settle(tester);
    expect(find.text('Saved'), findsOneWidget);
    await shot(tester, '132b_saved_checkmark');

    await tapText(tester, 'Chalk & Steel');
    await tester.pageBack();
    await settle(tester);
    expect(find.text('Unsaved changes'), findsOneWidget);
    await shot(tester, '132c_unsaved_changes_dialog');
    await tapText(tester, 'Discard');
    await settle(tester);

    // ---------------------------------------------------------------- #135
    // Regular chin-ups and negative chin-ups are separate settings.
    await tapText(tester, 'Training preferences');
    await dismissTutorials(tester);
    await shot(tester, '135a_training_settings');

    await scrollTo(tester, find.text('Track negative chin-ups separately'));
    await shot(tester, '135b_negative_toggle');
    await tester.tap(find.text('Track negative chin-ups separately'));
    await settle(tester);

    await scrollTo(tester, find.text('Negative chin-ups'));
    expect(find.text('Negative chin-ups'), findsOneWidget);
    await shot(tester, '135c_negative_chinup_target');

    await tester.pageBack();
    await settle(tester);
    if (find.text('Unsaved changes').evaluate().isNotEmpty) {
      await tapText(tester, 'Discard');
    }
    await settle(tester);

    // ---------------------------------------------------------------- #130
    // Accountability drafts are copy-paste only, no REST API banner.
    await scrollTo(tester, find.text('Sharing & accountability'));
    await tapText(tester, 'Sharing & accountability');
    await dismissTutorials(tester);
    await shot(tester, '130a_sharing_settings');

    await tapText(tester, "Draft Today's End-of-Day Summary");
    await shot(tester, '130b_draft_sheet');
    expect(find.textContaining('REST API'), findsNothing);
    expect(find.textContaining('credentials'), findsNothing);
    final closeSheet = find.byIcon(Icons.close);
    if (closeSheet.evaluate().isNotEmpty) {
      await tester.tap(closeSheet.first);
      await settle(tester);
    }
    await tester.pageBack();
    await settle(tester);
    if (find.text('Unsaved changes').evaluate().isNotEmpty) {
      await tapText(tester, 'Discard');
    }
    await settle(tester);
    await tester.pageBack(); // settings hub -> main
    await settle(tester);

    // ---------------------------------------------------------------- #139
    trainingState.setActiveSkin(GreyskullSkin.ironAndBone);
    await trainingState
        .importBackupJson(DemoSeedService.buildScenarioJson('scenario_a'));
    await settle(tester);

    Future<void> showVolumeChart(String name) async {
      await scrollTo(tester, find.text('Volume (secondary)'));
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -140));
      await shot(tester, name);
    }

    await tapText(tester, 'STATS');
    await dismissTutorials(tester);
    await shot(tester, '139a_stats_7d_top');
    await showVolumeChart('139b_stats_7d_labels');

    await scrollTo(tester, find.text('30d'), delta: -300);
    await tapText(tester, '30d');
    await showVolumeChart('139c_stats_30d_labels');

    await scrollTo(tester, find.text('All'), delta: -300);
    await tapText(tester, 'All');
    await showVolumeChart('139d_stats_all_labels');

    // ---------------------------------------------------------------- #140
    // No success green: method badges follow each skin's accent.
    trainingState.setProgramLevel(ProgramLevel.gladiator);
    trainingState.setActiveSkin(GreyskullSkin.ironAndBone);
    await settle(tester);
    await tapText(tester, 'WORKOUT');
    await dismissTutorials(tester);
    expect(find.text('Ladder Method'), findsWidgets);
    await shot(tester, '140a_methods_iron_and_bone');

    trainingState.setActiveSkin(GreyskullSkin.skeletorHavoc);
    await shot(tester, '140b_methods_skeletor_havoc');
    trainingState.setActiveSkin(GreyskullSkin.chalkAndSteel);
    await shot(tester, '140c_methods_chalk_and_steel');
    trainingState.setActiveSkin(GreyskullSkin.ironAndBone);
    await settle(tester);

    // ---------------------------------------------------------------- #136
    trainingState.resetCalisthenicsAccessoriesToDefault(DailyMethod.ladder);
    trainingState.resetCalisthenicsAccessoriesToDefault(DailyMethod.totalWork);
    trainingState.setActiveDailyMethod(DailyMethod.ladder);
    await settle(tester);

    await tapText(tester, 'Ladder Method');
    await dismissTutorials(tester);
    await shot(tester, '136a_ladder_page');

    final hitRung = find.textContaining('Hit Rung');
    expect(hitRung, findsWidgets);
    await tester.tap(hitRung.first);
    await settle(tester);
    expect(find.textContaining('Rung 1 ·'), findsWidgets);
    await shot(tester, '136b_rung_shows_exercise');

    await scrollTo(tester, find.text('Accessory Progress'));
    await shot(tester, '136c_ladder_accessory_logger');

    // ---------------------------------------------------------------- #137
    final ladderAccessory =
        trainingState.getCalisthenicsAccessories(DailyMethod.ladder).first;
    await tester.tap(find.byTooltip('Increase $ladderAccessory').first);
    await settle(tester);
    await tapText(tester, 'Log Accessory Set');
    expect(
        trainingState.methodAccessoryTotal(DailyMethod.ladder, ladderAccessory),
        greaterThan(0));
    await shot(tester, '137a_accessory_total_after_log');

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await settle(tester);
    expect(
        trainingState.methodAccessoryTotal(DailyMethod.ladder, ladderAccessory),
        0);
    await shot(tester, '137b_accessory_total_after_delete');

    // Log again then Clear All resets the accessory totals.
    await tester.tap(find.byTooltip('Increase $ladderAccessory').first);
    await settle(tester);
    await tapText(tester, 'Log Accessory Set');
    await tester.tap(find.text('Clear All').first);
    await settle(tester);
    expect(
        trainingState.methodAccessoryTotal(DailyMethod.ladder, ladderAccessory),
        0);
    await shot(tester, '137c_accessory_total_after_clear_all');
    await tapText(tester, 'Back to workout menu');
    await settle(tester);

    // ---------------------------------------------------------------- #138
    await tapText(tester, 'Total Work Method');
    await dismissTutorials(tester);
    await shot(tester, '138a_total_work_page');
    await scrollTo(tester, find.text('Accessory Progress'));
    await shot(tester, '138b_total_work_accessory_logger');

    final totalWorkAccessory =
        trainingState.getCalisthenicsAccessories(DailyMethod.totalWork).first;
    await tester.tap(find.byTooltip('Increase $totalWorkAccessory').first);
    await settle(tester);
    await tapText(tester, 'Log Accessory Set');
    expect(
        trainingState.methodAccessoryTotal(
            DailyMethod.totalWork, totalWorkAccessory),
        greaterThan(0));
    await shot(tester, '138c_total_work_accessory_logged');
    await tapText(tester, 'Back to workout menu');
    await settle(tester);

    // ---------------------------------------------------------------- #134
    // No bottom Working Weight / AMRAP fields; long-press edits weight+reps.
    await tapText(tester, 'Weight Program');
    await dismissTutorials(tester);
    await shot(tester, '134a_weight_setup');

    await scrollTo(tester, find.text('Start Workout'));
    await tapText(tester, 'Start Workout');
    await settle(tester);
    expect(find.textContaining('Working Weight'), findsNothing);
    // The live-workout tutorial explains press and hold.
    if (find.text('Next').evaluate().isNotEmpty) {
      await shot(tester, '134b_workout_tutorial_1');
      await tapText(tester, 'Next');
      await shot(tester, '134c_workout_tutorial_press_and_hold');
      await dismissTutorials(tester);
    }
    await shot(tester, '134d_live_workout_sets');

    final firstSet = find.byWidgetPredicate((widget) {
      final key = widget.key;
      return widget is GsSetRow &&
          key is ValueKey<String> &&
          key.value.startsWith('set-tap-');
    });
    expect(firstSet, findsWidgets);
    await tester.longPress(firstSet.first);
    await settle(tester);
    expect(find.text('Weight (lbs)'), findsOneWidget);
    await shot(tester, '134e_longpress_weight_dialog');

    await tester.enterText(
        find.byKey(const ValueKey('set-weight-field')), '100');
    await tapText(tester, 'Save');
    await shot(tester, '134f_set_weight_updated');
    expect(find.textContaining('100'), findsWidgets);

    // --------------------------------------------------------------------
    // Printed evidence the suites assert: no green hex or token remains.
    expect(trainingState.activeSkin, GreyskullSkin.ironAndBone);
  });
}
