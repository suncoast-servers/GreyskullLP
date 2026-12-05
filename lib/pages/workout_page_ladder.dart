import 'dart:async';

import 'package:flutter/material.dart';
import 'package:greyskull_lp/ui/gs_icon.dart';
import 'package:greyskull_lp/ui/gs_dialog.dart';
import 'package:greyskull_lp/models/accountability_post.dart';
import 'package:greyskull_lp/models/training_state.dart';
import 'package:greyskull_lp/services/calisthenics_reminder_service.dart';
import 'package:greyskull_lp/themes/theme.dart';
import 'package:greyskull_lp/widgets/accountability_post_sheet.dart';
import 'package:greyskull_lp/widgets/method_accessory_logger.dart';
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

  static const kPushUps = 'Push-ups';
  static const kChinUps = 'Chin-ups';
  static const kNegativeChinUps = 'Negative chin-ups';

  /// "Rung 3 · Push-ups · 3 reps" lines for one ladder.
  static List<String> _rungLines(List<int> rungs, List<String> exercises) => [
        for (var i = 0; i < rungs.length; i++)
          'Rung ${i + 1} · ${i < exercises.length ? exercises[i] : kChinUps} · ${rungs[i]} rep${rungs[i] == 1 ? '' : 's'}',
      ];

  void _completeRung() {
    trainingState.recordLadderRung();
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

    final totalReps = trainingState.activeLadderTotalReps;
    final peak = trainingState.activeLadderPeakRung;
    final pushUps = trainingState.ladderRepsFor(kPushUps);
    final chinUps = trainingState.ladderRepsFor(kChinUps);
    final negatives = trainingState.ladderRepsFor(kNegativeChinUps);
    final exercise = trainingState.activeLadderExercise;

    final accessorySummaries = trainingState
        .methodAccessoryLogs(DailyMethod.ladder)
        .map((log) => '${log.name} (${log.formattedValue})')
        .toList();
    final optional =
        accessorySummaries.isEmpty ? 'None' : accessorySummaries.join(', ');

    final exerciseLists = [
      ...trainingState.activeCompletedLadderExercises,
      if (trainingState.activeCurrentLadderRungs.isNotEmpty)
        trainingState.activeCurrentLadderExercises,
    ];
    final ladderBreakdown = allLadders
        .asMap()
        .entries
        .map((e) =>
            'Ladder ${e.key + 1}:\n${_rungLines(e.value, exerciseLists[e.key]).join('\n')}')
        .join('\n');

    unawaited(CalisthenicsReminderService.cancel());

    final details = 'Push-ups: $pushUps\n'
        'Chin-ups: $chinUps\n'
        'Negative chin-ups: $negatives\n'
        'Total Reps: $totalReps\n'
        'Ladders completed: ${allLadders.length}\n'
        'Peak Rung: $peak\n'
        'Optional Accessories: $optional\n\n'
        'Ladders Breakdown:\n$ladderBreakdown';

    final draft = trainingState.logDailyMethodSession(
      method: DailyMethod.ladder,
      pushUps: pushUps,
      chinUps: chinUps,
      negativeChinUps: negatives,
      optionalExerciseSummary: optional,
      title: 'Ladder Method Session ($exercise)',
      customDetails: details,
      metadata: {
        'exercise': exercise,
        'totalReps': totalReps,
        'peakRung': peak,
        'laddersCount': allLadders.length,
        'ladders': allLadders,
        'ladderExercises': exerciseLists,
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
        final currentRungs = trainingState.activeCurrentLadderRungs;
        final selectedExercise = trainingState.activeLadderExercise;
        final currentExercises = trainingState.activeCurrentLadderExercises;
        final completedExercises = trainingState.activeCompletedLadderExercises;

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
                      segments: [
                        const ButtonSegment(
                            value: kChinUps,
                            label: Text('Chin-ups'),
                            icon: GsIcon('train', size: 18)),
                        if (trainingState.trackNegativeChinUps ||
                            selectedExercise == kNegativeChinUps)
                          const ButtonSegment(
                              value: kNegativeChinUps,
                              label: Text('Negatives')),
                        const ButtonSegment(
                            value: kPushUps, label: Text('Push-ups')),
                      ],
                      selected: {selectedExercise},
                      onSelectionChanged: (set) =>
                          trainingState.setLadderExercise(set.first),
                    ),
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
                          : _rungLines(currentRungs, currentExercises)
                              .join('\n'),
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

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.subtleFill(context),
                      child: Text('#${idx + 1}'),
                    ),
                    title: Text(
                        _rungLines(rungs, completedExercises[idx]).join('\n')),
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
            const MethodAccessoryLogger(method: DailyMethod.ladder),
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
