import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greyskull_lp/models/training_state.dart';
import 'package:greyskull_lp/pages/settings/appearance_settings_page.dart';
import 'package:greyskull_lp/themes/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _open(WidgetTester t) async {
  await t.pumpWidget(MaterialApp(
    theme: AppTheme.themeFor(trainingState.activeSkin),
    home: Builder(
      builder: (c) => Scaffold(
        body: TextButton(
          onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(
              builder: (_) => const AppearanceSettingsPage())),
          child: const Text('open'),
        ),
      ),
    ),
  ));
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
}

Future<void> _change(WidgetTester t) async {
  await t.tap(find.textContaining('Skeletor').first);
  await t.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('no change means no prompt', (t) async {
    await _open(t);
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text('Unsaved changes'), findsNothing);
    expect(find.byType(AppearanceSettingsPage), findsNothing);
  });

  testWidgets('change then back prompts; Discard reverts', (t) async {
    await _open(t);
    final before = trainingState.activeSkin;
    await _change(t);
    expect(trainingState.activeSkin, isNot(before));
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text('Unsaved changes'), findsOneWidget);
    await t.tap(find.text('Discard'));
    await t.pumpAndSettle();
    expect(trainingState.activeSkin, before);
    expect(find.byType(AppearanceSettingsPage), findsNothing);
  });

  testWidgets('Save persists and leaving does not prompt', (t) async {
    await _open(t);
    final before = trainingState.activeSkin;
    await _change(t);
    final changed = trainingState.activeSkin;
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('Saved'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text('Unsaved changes'), findsNothing);
    expect(trainingState.activeSkin, changed);
    trainingState.setActiveSkin(before);
  });
}
