import 'package:flutter_test/flutter_test.dart';
import 'package:greyskull_lp/models/training_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Negative chin-ups (#135)', () {
    test('3 regular + 8 negatives stay separate and round-trip', () {
      final state = TrainingState();
      state.addFrequencySet(pushUps: 0, chinUps: 3, negativeChinUps: 8);
      expect(state.todayFrequencyChinUps, 3);
      expect(state.todayFrequencyNegativeChinUps, 8);
      final revived =
          FrequencySet.fromJsonMap(state.todayFrequencySets.first.toJsonMap());
      expect(revived.chinUps, 3);
      expect(revived.negativeChinUps, 8);
    });

    test('old usedNegatives sets and history entries migrate to negatives', () {
      final set = FrequencySet.fromJsonMap({
        'pushUps': 5,
        'chinUps': 6,
        'usedNegatives': true,
      });
      expect(set.chinUps, 0);
      expect(set.negativeChinUps, 6);

      final entry = HistoryEntry.fromJsonMap({
        'timestamp': DateTime.now().toIso8601String(),
        'title': 'Ladder',
        'category': 'daily',
        'method': 'ladder',
        'chinUps': 12,
        'details': 'Exercise: Chin-ups (negatives used)',
      });
      expect(entry.chinUps, 0);
      expect(entry.negativeChinUps, 12);

      final plain = HistoryEntry.fromJsonMap({
        'timestamp': DateTime.now().toIso8601String(),
        'title': 'Ladder',
        'category': 'daily',
        'chinUps': 12,
        'details': 'Exercise: Chin-ups',
      });
      expect(plain.chinUps, 12);
      expect(plain.negativeChinUps, isNull);
    });
  });

  group('Ladder rungs and accessories (#136, #137)', () {
    test('each rung records its exercise and totals split per exercise', () {
      final state = TrainingState();
      state.setLadderExercise('Push-ups');
      state.recordLadderRung();
      state.setLadderExercise('Negative chin-ups');
      state.recordLadderRung();
      expect(state.activeCurrentLadderExercises,
          ['Push-ups', 'Negative chin-ups']);
      expect(state.ladderRepsFor('Push-ups'), 1);
      expect(state.ladderRepsFor('Negative chin-ups'), 2);
      state.finishCurrentLadder();
      expect(state.activeCompletedLadderExercises.first.length, 2);
      expect(state.ladderRepsFor('Negative chin-ups'), 2);
    });

    test('accessory totals sum, delete subtracts, clear resets', () {
      final state = TrainingState();
      state.logMethodAccessory(DailyMethod.ladder, 'Dips', value: 5);
      state.logMethodAccessory(DailyMethod.ladder, 'Dips', value: 8);
      state.logMethodAccessory(DailyMethod.ladder, 'Dips', value: 3);
      expect(state.methodAccessoryTotal(DailyMethod.ladder, 'Dips'), 16);
      state.removeMethodAccessoryLog(DailyMethod.ladder, 1);
      expect(state.methodAccessoryTotal(DailyMethod.ladder, 'Dips'), 8);
      state.clearMethodAccessories(DailyMethod.ladder);
      expect(state.methodAccessoryTotal(DailyMethod.ladder, 'Dips'), 0);
    });

    test('ladder accessory style is per accessory and persists (#136)',
        () async {
      final state = TrainingState();
      expect(state.isLadderStyleAccessory('Dips'), isFalse);
      expect(state.nextLadderAccessoryRung('Dips'), 1);

      state.setAccessoryLadderStyle('Dips', true);
      expect(state.isLadderStyleAccessory('Dips'), isTrue);
      expect(state.isLadderStyleAccessory('Inverted Rows'), isFalse);

      state.logMethodAccessory(DailyMethod.ladder, 'Dips', value: 1);
      state.logMethodAccessory(DailyMethod.ladder, 'Dips', value: 2);
      expect(state.nextLadderAccessoryRung('Dips'), 3);
      expect(state.methodAccessoryTotal(DailyMethod.ladder, 'Dips'), 3);

      final revived = TrainingState();
      await revived.importBackupJson(state.exportBackupJson());
      expect(revived.isLadderStyleAccessory('Dips'), isTrue);
      expect(revived.nextLadderAccessoryRung('Dips'), 3);
    });

    test('timed accessories stay straight sets (#136)', () {
      final state = TrainingState();
      state.setAccessoryLadderStyle('Planks', true);
      expect(state.isLadderStyleAccessory('Planks'), isFalse);
    });

    test('ladder session reset also clears accessories', () {
      final state = TrainingState();
      state.logMethodAccessory(DailyMethod.ladder, 'Dips', value: 5);
      state.resetActiveLadderSession();
      expect(state.methodAccessoryLogs(DailyMethod.ladder), isEmpty);
    });
  });

  group('Total work accessories (#138)', () {
    test('log, delete one, clear all', () {
      final state = TrainingState();
      state.logMethodAccessory(DailyMethod.totalWork, 'Planks', value: 30);
      state.logMethodAccessory(DailyMethod.totalWork, 'Planks', value: 45);
      expect(state.methodAccessoryTotal(DailyMethod.totalWork, 'Planks'), 75);
      expect(state.methodAccessoryTotal(DailyMethod.ladder, 'Planks'), 0);
      state.removeMethodAccessoryLog(DailyMethod.totalWork, 0);
      expect(state.methodAccessoryTotal(DailyMethod.totalWork, 'Planks'), 45);
      state.resetActiveTotalWorkSession();
      expect(state.methodAccessoryTotal(DailyMethod.totalWork, 'Planks'), 0);
    });
  });
}
