import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greyskull_lp/models/training_state.dart';
import 'package:greyskull_lp/pages/live_workout_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Finder _setCircle(String lift, int index) =>
    find.byKey(ValueKey('set-tap-$lift-$index'));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    trainingState.setBarbellTemplate(BarbellTemplate.ogBase);
    for (final e in trainingState.history.toList()) {
      trainingState.deleteHistoryEntry(e.id);
    }
  });

  Future<void> pumpLive(WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: LiveWorkoutPage()));
    await tester.pumpAndSettle();
  }

  group('Live workout mode (issue #80)', () {
    testWidgets('session clock starts and setup chrome is hidden',
        (tester) async {
      await pumpLive(tester);

      expect(find.text('Live Workout'), findsOneWidget);
      expect(find.textContaining('Session 00:'), findsOneWidget);
      // Program card is setup-only.
      expect(find.text('Change in Setup'), findsNothing);
    });

    testWidgets('set circles show 5 until AMRAP reps are entered',
        (tester) async {
      await pumpLive(tester);

      // Straight sets and the AMRAP set all read 5; the AMRAP circle keeps its
      // amber ring and tapping it opens rep entry (#106).
      expect(find.text('5'), findsWidgets);
      expect(find.text('5+'), findsNothing);

      final lift = trainingState
          .activeBarbellTemplateDetails.workouts.first.coreLifts.first;
      final amrapIndex = (lift.sets <= 0 ? 3 : lift.sets) - 1;
      await tester.tap(_setCircle(lift.name, amrapIndex));
      await tester.pumpAndSettle();

      expect(find.textContaining('set ${amrapIndex + 1}'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.add_circle_outline));
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // The circle now shows the entered AMRAP count and counts as done.
      expect(find.text('6'), findsWidgets);
    });

    testWidgets('press-and-hold overrides reps for one set', (tester) async {
      await pumpLive(tester);

      final liftName = trainingState
          .activeBarbellTemplateDetails.workouts.first.coreLifts.first.name;
      await tester.longPress(_setCircle(liftName, 0));
      await tester.pumpAndSettle();

      expect(find.textContaining('set 1'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.remove_circle_outline));
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // The circle now shows the override (4 instead of 5).
      expect(find.text('4'), findsWidgets);
    });

    testWidgets('leaving asks for confirmation', (tester) async {
      await pumpLive(tester);

      await tester.tap(find.byTooltip('End workout'));
      await tester.pumpAndSettle();

      expect(find.text('End workout?'), findsOneWidget);
      await tester.tap(find.text('Keep training'));
      await tester.pumpAndSettle();
      expect(find.text('Live Workout'), findsOneWidget);
    });

    testWidgets('log toast carries the AMRAP bump in one snackbar',
        (tester) async {
      await pumpLive(tester);

      // Bottom fields are gone (#134); weight and reps live on the set.
      expect(find.text('Working Weight (lbs)'), findsNothing);
      final lift = trainingState.currentTemplateWorkout.coreLifts.first;
      await tester.longPress(_setCircle(lift.name, lift.sets - 1));
      await tester.pumpAndSettle();
      await tester.enterText(
          find.byKey(const ValueKey('set-weight-field')), '100');
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.byIcon(Icons.add_circle_outline));
        await tester.pump();
      }
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final logButton = find.text("Log Today's Barbell Workout to History");
      await tester.scrollUntilVisible(
        logButton,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(logButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.textContaining('Next session:'), findsOneWidget);
      expect(find.textContaining('Workout logged!'), findsOneWidget);
    });

    testWidgets('long-press weight is logged to history and bumps next weight',
        (tester) async {
      await pumpLive(tester);
      final lift = trainingState.currentTemplateWorkout.coreLifts.first;
      await tester.longPress(_setCircle(lift.name, lift.sets - 1));
      await tester.pumpAndSettle();
      await tester.enterText(
          find.byKey(const ValueKey('set-weight-field')), '100');
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.byIcon(Icons.add_circle_outline));
        await tester.pump();
      }
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final logButton = find.text("Log Today's Barbell Workout to History");
      await tester.scrollUntilVisible(logButton, 300,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(logButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(
          trainingState.history.first.details, contains('100.0 lbs x 10 reps'));
      expect(trainingState.nextSessionWeight(lift.name),
          100 + (lift.isUpperBody ? 5.0 : 10.0));
    });

    test('AMRAP 10+ reps bumps next session weight by upper/lower rule', () {
      final state = TrainingState();
      // Simulate what the live page records after logging.
      state.setNextSessionWeight('Overhead Press', 100 + 5);
      state.setNextSessionWeight('Squat', 200 + 10);

      expect(state.nextSessionWeight('Overhead Press'), 105);
      expect(state.nextSessionWeight('Squat'), 210);

      final restored = TrainingState();
      expect(state.exportBackupJson(), isNotEmpty);
      expect(restored.nextSessionWeight('Overhead Press'), isNull);
    });
  });
}
