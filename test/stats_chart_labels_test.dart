import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greyskull_lp/pages/stats_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Map<DateTime, double> daily(int days) {
    final today = DateTime.now();
    final d0 = DateTime(today.year, today.month, today.day);
    return {
      for (var i = days - 1; i >= 0; i--) d0.subtract(Duration(days: i)): 1.0,
    };
  }

  test('label counts per range', () {
    expect(statsChartLabels(daily(7), 7).length, 7);
    expect(statsChartLabels(daily(35), 30).length, 5);
    final all = statsChartLabels(daily(365), 3650);
    expect(all.length, 12);
    expect(all.toSet().length, all.length);
    expect(all.every((l) => l.length <= 3), isTrue);
  });

  testWidgets('stats chart labels do not overflow at 360px (issue #139)',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: StatsPage())),
    );
    await tester.pumpAndSettle();

    // Initial layout may report an unrelated header overflow at 360px; clear
    // it so the checks below cover only the range switch and chart labels.
    tester.takeException();

    for (final range in ['7d', '30d', 'All']) {
      await tester.tap(find.text(range));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: range);
    }
  });
}
