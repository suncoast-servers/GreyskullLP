import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greyskull_lp/models/training_state.dart';
import 'package:greyskull_lp/pages/settings/accessory_settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    trainingState.resetCalisthenicsAccessoriesToDefault(DailyMethod.frequency);
    trainingState.resetCalisthenicsAccessoriesToDefault(DailyMethod.ladder);
    trainingState.resetCalisthenicsAccessoriesToDefault(DailyMethod.totalWork);
  });

  testWidgets('settings hosts accessory configuration for every method',
      (tester) async {
    tester.view.physicalSize = const Size(900, 6000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Only the active method is listed (#129).
    trainingState.setActiveDailyMethod(DailyMethod.frequency);
    await tester.pumpWidget(const MaterialApp(home: AccessorySettingsPage()));
    await tester.pumpAndSettle();
    expect(find.text('Ladder Accessory Style'), findsNothing);
    expect(find.text('Ladder Method'), findsNothing);
    expect(find.text('Total Work Method'), findsNothing);

    trainingState.setActiveDailyMethod(DailyMethod.ladder);
    await tester.pumpAndSettle();
    expect(find.text('Calisthenics Accessories'), findsOneWidget);
    expect(find.text('Dips'), findsWidgets);
    expect(find.text('Inverted Rows'), findsWidgets);

    // Per-accessory ladder style (#136). Timed accessories stay on sets.
    expect(find.text('Ladder Accessory Style'), findsOneWidget);
    final dipsSwitch = find.widgetWithText(SwitchListTile, 'Dips');
    expect(dipsSwitch, findsOneWidget);
    await tester.tap(dipsSwitch);
    await tester.pumpAndSettle();
    expect(trainingState.isLadderStyleAccessory('Dips'), isTrue);
    expect(find.text('Ladder: 1, 2, 3 reps and up'), findsWidgets);
    trainingState.setAccessoryLadderStyle('Dips', false);
  });
}
