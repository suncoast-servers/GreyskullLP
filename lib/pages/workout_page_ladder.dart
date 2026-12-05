import 'dart:async';

import 'package:flutter/material.dart';
import 'package:greyskull_lp/ui/gs_dialog.dart';
import 'package:greyskull_lp/models/accountability_post.dart';
import 'package:greyskull_lp/models/training_state.dart';
import 'package:greyskull_lp/services/calisthenics_reminder_service.dart';
import 'package:greyskull_lp/themes/theme.dart';
import 'package:greyskull_lp/widgets/accountability_post_sheet.dart';
import 'package:greyskull_lp/widgets/method_lift_row.dart';
import 'package:greyskull_lp/widgets/tutorial_overlay.dart';

class WorkoutPageLadder extends StatefulWidget {
  const WorkoutPageLadder({super.key});

  @override
  State<WorkoutPageLadder> createState() => _WorkoutPageLadderState();
}

class _WorkoutPageLadderState extends State<WorkoutPageLadder> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Tutorials.showIfNeeded(context, 'ladder');
      }
    });
  }

  final Map<String, int> _accessoryValues = {};
  final Set<String> _touchedAccessories = {};

  String _unitFor(String name) => TrainingState.measurementForAccessory(name) ==
          AccessoryMeasurement.seconds
      ? 's'
      : 'reps';

  int _stepFor(String name) => TrainingState.measurementForAccessory(name) ==
          AccessoryMeasurement.seconds
      ? 5
      : 1;

  int _accessoryValue(String name) => _accessoryValues[name] ?? 0;

  void _logAccessoryRung(String name) {
    final rung = trainingState.nextLadderAccessoryRung(name);
    trainingState.logLadderAccessory(
      name,
      value: rung,
      unit: TrainingState.measurementForAccessory(name),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Logged $name rung $rung.')),
    );
  }

  int _flushTouchedAccessories() {
    var logged = 0;
    for (final name in _touchedAccessories) {
      final value = _accessoryValue(name);
      if (value <= 0) continue;
      trainingState.logLadderAccessory(
        name,
        value: value,
        unit: TrainingState.measurementForAccessory(name),
      );
      logged++;
    }
    _touchedAccessories.clear();
    if (logged > 0) setState(() => _accessoryValues.clear());
    return logged;
  }

  void _logAccessories() {
    final logged = _flushTouchedAccessories();
    if (logged == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Choose at least one accessory value to log.')),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Accessory set logged.')),
    );
  }

  void _completeRung() {
    trainingState.recordLadderRung(
        exercise: trainingState.activeLadderExercise);
    unawaited(CalisthenicsReminderService.noteSetLogged());
  }

  void _undoRung() {
    trainingState.undoLadderRung();
  }

  void _finishCurrentLadder() {
    if (trainingState.activeCurrentLadderRungs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Complete at least one rung before finishing the ladder.')),
      );
      return;
    }

    final finishedRungs =
        List<int>.from(trainingState.activeCurrentLadderRungs);
    final ladderNum = trainingState.activeCompletedLadders.length + 1;
    trainingState.finishCurrentLadder();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Completed Ladder #$ladderNum (${finishedRungs.join("-")}). Take a partner-paced rest and begin next ladder!',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _logSession() {
    final allLadders =
        List<List<int>>.from(trainingState.activeCompletedLadders);
    if (trainingState.activeCurrentLadderRungs.isNotEmpty) {
      allLadders.add(List<int>.from(trainingState.activeCurrentLadderRungs));
    }

    if (allLadders.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Complete at least one ladder before logging to history.')),
      );
      return;
    }

    final exercise = trainingState.activeLadderExercise;
    final usedNegatives = trainingState.activeLadderUsedNegatives;
    final totalReps = trainingState.activeLadderTotalReps;
    final peak = trainingState.activeLadderPeakRung;
    final repsByExercise = trainingState.activeLadderRepsByExercise;

    final allLadderExercises = List<List<String>>.from(
        trainingState.activeCompletedLadderRungExercises);
    if (trainingState.activeCurrentLadderRungs.isNotEmpty) {
      allLadderExercises.add(
          List<String>.from(trainingState.activeCurrentLadderRungExercises));
    }

    _flushTouchedAccessories();
    final accessorySummaries = trainingState.todayLadderAccessories
        .map((log) => '${log.name} (${log.formattedValue})')
        .toList();
    final optional = accessorySummaries.isEmpty
        ? 'None configured'
        : accessorySummaries.join(', ');

    final ladderBreakdown = allLadders.asMap().entries.map((e) {
      final exercises = e.key < allLadderExercises.length
          ? allLadderExercises[e.key]
          : const <String>[];
      final rungs = e.value
          .asMap()
          .entries
          .map((r) =>
              '${r.key + 1}. ${r.key < exercises.length ? exercises[r.key] : exercise} x ${r.value}')
          .join(', ');
      return 'Ladder ${e.key + 1}: $rungs (${e.value.fold<int>(0, (s, r) => s + r)} reps)';
    }).join('\n');

    unawaited(CalisthenicsReminderService.cancel());

    final pushUps = repsByExercise['Push-ups'] ?? 0;
    final chinUps = repsByExercise['Chin-ups'] ?? 0;

    final details =
        'Exercise: ${repsByExercise.isEmpty ? exercise : repsByExercise.keys.join(' + ')}${usedNegatives ? ' (negatives used)' : ''}\n'
        'Total Reps: $totalReps\n'
        'Ladders completed: ${allLadders.length}\n'
        'Peak Rung: $peak\n'
        'Optional Accessories: $optional\n\n'
        'Ladders Breakdown:\n$ladderBreakdown';

    final draft = trainingState.logDailyMethodSession(
      method: DailyMethod.ladder,
      pushUps: pushUps,
      chinUps: chinUps,
      usedNegatives: usedNegatives,
      optionalExerciseSummary: optional,
      title: 'Ladder Method Session ($exercise)',
      customDetails: details,
      metadata: {
        'exercise': exercise,
        'totalReps': totalReps,
        'peakRung': peak,
        'laddersCount': allLadders.length,
        'ladders': allLadders,
        'rungExercises': allLadderExercises,
        'repsByExercise': repsByExercise,
        'accessories': accessorySummaries,
      },
    );

    showDialog<void>(
      context: context,
      builder: (ctx) => GsAlertDialog(
        title: const Text('Ladder Session Saved'),
        content: Text(
          'Saved $totalReps reps of $exercise across ${allLadders.length} ladder(s) (Peak rung: $peak).\n\n'
          'Would you like to clear this active session?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Keep Numbers'),
          ),
          ElevatedButton(
            onPressed: () {
              trainingState.resetActiveLadderSession();
              setState(() {
                _accessoryValues.clear();
                _touchedAccessories.clear();
              });
              Navigator.of(ctx).pop();
            },
            child: const Text('Clear Session'),
          ),
        ],
      ),
    ).then((_) {
      if (!mounted) return;
      if (trainingState.accountabilityMode ==
              AccountabilityPostMode.onWorkoutComplete &&
          draft != null) {
        AccountabilityPostSheet.show(context, draft: draft);
      } else if (trainingState.accountabilityMode ==
              AccountabilityPostMode.manual &&
          draft != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Ladder session logged to history'),
            action: SnackBarAction(
              label: 'Post to Forum',
              onPressed: () =>
                  AccountabilityPostSheet.show(context, draft: draft),
            ),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: trainingState,
      builder: (context, _) {
        final currentLadderNum =
            trainingState.activeCompletedLadders.length + 1;
        final nextRung = trainingState.activeLadderNextRung;
        final totalReps = trainingState.activeLadderTotalReps;
        final peakRung = trainingState.activeLadderPeakRung;
        final completedLadders = trainingState.activeCompletedLadders;
        final completedExercises =
            trainingState.activeCompletedLadderRungExercises;
        final currentRungs = trainingState.activeCurrentLadderRungs;
        final currentExercises = trainingState.activeCurrentLadderRungExercises;
        final selectedExercise = trainingState.activeLadderExercise;
        final usedNegatives = trainingState.activeLadderUsedNegatives;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ladder Method',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 4),
                Text(
                  'Ascend rungs (1, 2, 3…) per ladder. Rest in a partner-paced rhythm.',
                  style: TextStyle(color: AppTheme.mutedText(context)),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Movement Selection
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Select Movement:',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                            value: 'Chin-ups',
                            label: Text('Chin-ups (Primary)'),
                            icon: Icon(Icons.fitness_center)),
                        ButtonSegment(
                            value: 'Push-ups', label: Text('Push-ups')),
                      ],
                      selected: {selectedExercise},
                      onSelectionChanged: (set) =>
                          trainingState.setLadderExercise(set.first),
                    ),
                    if (selectedExercise == 'Chin-ups') ...[
                      const SizedBox(height: 6),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                            'Used negatives instead of full chin-ups'),
                        subtitle: const Text(
                            'Jump/step to top, lower under control for 5–6s'),
                        value: usedNegatives,
                        onChanged: (val) =>
                            trainingState.setLadderUsedNegatives(val),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Session Stats Header
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _StatColumn(label: 'Total Reps', value: '$totalReps'),
                    _StatColumn(
                      label: 'Ladders Done',
                      value:
                          '${completedLadders.length + (currentRungs.isNotEmpty ? 1 : 0)}',
                    ),
                    _StatColumn(label: 'Peak Rung', value: '$peakRung'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Active Ladder Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Current ladder #$currentLadderNum',
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.bold),
                        ),
                        if (currentRungs.isNotEmpty)
                          TextButton.icon(
                            onPressed: _undoRung,
                            icon: const Icon(Icons.undo, size: 16),
                            label: const Text('Undo Rung'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      currentRungs.isEmpty
                          ? 'Starting fresh ladder. First rung is 1 rep.'
                          : 'Rungs completed: ${currentRungs.asMap().entries.map((e) => '${e.value} ${e.key < currentExercises.length ? currentExercises[e.key] : selectedExercise}').join(" → ")} (${currentRungs.fold<int>(0, (s, r) => s + r)} reps)',
                      style: const TextStyle(fontSize: 15),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: _completeRung,
                            icon: const Icon(Icons.check),
                            label: Text(
                                'Hit Rung $nextRung ($nextRung rep${nextRung == 1 ? '' : 's'})'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: currentRungs.isEmpty
                              ? null
                              : _finishCurrentLadder,
                          child: const Text('Finish Ladder'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Completed Ladders
            if (completedLadders.isNotEmpty) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Completed Ladders (${completedLadders.length}):',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  TextButton(
                    onPressed: () => trainingState.resetActiveLadderSession(),
                    child: Text('Reset',
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ...completedLadders.asMap().entries.map((entry) {
                final idx = entry.key;
                final rungs = entry.value;
                final reps = rungs.fold<int>(0, (s, r) => s + r);
                final exercises = idx < completedExercises.length
                    ? completedExercises[idx]
                    : const <String>[];
                final rungLabels = rungs
                    .asMap()
                    .entries
                    .map((r) =>
                        '${r.value} ${r.key < exercises.length ? exercises[r.key] : selectedExercise}')
                    .toList();

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.subtleFill(context),
                      child: Text('#${idx + 1}'),
                    ),
                    title: Text('Rungs: ${rungLabels.join(" - ")}'),
                    subtitle: Text('Volume: $reps reps (Peak: ${rungs.last})'),
                    trailing: IconButton(
                      icon: Icon(Icons.delete_outline,
                          color: AppTheme.mutedText(context)),
                      onPressed: () => trainingState.removeCompletedLadder(idx),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 16),
            ],

            // Accessories (configured in Settings) - same rows as push/chins.
            const Text(
              'Accessories',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Builder(builder: (context) {
              final accessories =
                  trainingState.getCalisthenicsAccessories(DailyMethod.ladder);
              if (accessories.isEmpty) {
                return Text(
                  'No accessories configured. Add them in Settings → Calisthenics Accessories.',
                  style: TextStyle(
                      fontSize: 12, color: AppTheme.mutedText(context)),
                );
              }
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Accessory Progress',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(height: 10),
                      ...accessories.map((name) => MethodLiftProgressRow(
                            label: name,
                            current: trainingState
                                    .ladderAccessoryLogFor(name)
                                    ?.value ??
                                0,
                            target: TrainingState.defaultAccessoryValue(name),
                            unit: _unitFor(name),
                          )),
                      ...accessories.map((name) {
                        if (trainingState.isLadderStyleAccessory(name)) {
                          final nextRung =
                              trainingState.nextLadderAccessoryRung(name);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '$name ladder: next rung $nextRung',
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _logAccessoryRung(name),
                                  icon: const Icon(Icons.add, size: 16),
                                  label: Text('Log Rung $nextRung'),
                                ),
                              ],
                            ),
                          );
                        }
                        return MethodLiftCounterRow(
                          label: name,
                          value: _accessoryValue(name),
                          unit: _unitFor(name),
                          step: _stepFor(name),
                          onChanged: (next) => setState(() {
                            _accessoryValues[name] = next;
                            _touchedAccessories.add(name);
                          }),
                        );
                      }),
                      const SizedBox(height: 4),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _logAccessories,
                          icon: const Icon(Icons.add_task),
                          label: const Text('Log Accessory Set'),
                        ),
                      ),
                      if (trainingState.todayLadderAccessories.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Logged Accessory Sets',
                              style: TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            TextButton(
                              onPressed:
                                  trainingState.clearTodayLadderAccessories,
                              child: Text(
                                'Clear Accessories',
                                style: TextStyle(
                                    color: Theme.of(context).colorScheme.error),
                              ),
                            ),
                          ],
                        ),
                        ...trainingState.todayLadderAccessories
                            .asMap()
                            .entries
                            .map((entry) => ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                      '${entry.value.name} · ${entry.value.formattedValue}'),
                                  trailing: IconButton(
                                    tooltip: 'Delete accessory set',
                                    icon: const Icon(Icons.delete_outline,
                                        size: 20),
                                    onPressed: () => trainingState
                                        .removeLadderAccessoryLog(entry.key),
                                  ),
                                )),
                      ],
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 20),

            // Save Session to History
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: (completedLadders.isEmpty && currentRungs.isEmpty)
                  ? null
                  : _logSession,
              icon: const Icon(Icons.save),
              label: const Text(
                'Log Ladder Session to History',
                style: TextStyle(fontSize: 16),
              ),
            ),
            const SizedBox(height: 32),
          ],
        );
      },
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label,
            style: TextStyle(fontSize: 12, color: AppTheme.mutedText(context))),
      ],
    );
  }
}
