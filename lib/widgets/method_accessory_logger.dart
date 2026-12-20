import 'package:flutter/material.dart';
import 'package:greyskull_lp/models/training_state.dart';
import 'package:greyskull_lp/themes/theme.dart';
import 'package:greyskull_lp/widgets/method_lift_row.dart';

/// Accessory logging for the ladder and total work pages (#136, #138).
///
/// Mirrors the frequency page: progress bars show the sum of every logged
/// accessory set, each set can be deleted, and Clear All resets the list.
class MethodAccessoryLogger extends StatefulWidget {
  const MethodAccessoryLogger({super.key, required this.method});

  final DailyMethod method;

  @override
  State<MethodAccessoryLogger> createState() => _MethodAccessoryLoggerState();
}

class _MethodAccessoryLoggerState extends State<MethodAccessoryLogger> {
  final Map<String, int> _values = {};
  final Set<String> _touched = {};

  bool _isSeconds(String name) =>
      TrainingState.measurementForAccessory(name) ==
      AccessoryMeasurement.seconds;

  int _valueFor(String name) => _values[name] ?? 0;

  void _logSet() {
    for (final name in _touched) {
      final value = _valueFor(name);
      if (value > 0) {
        trainingState.logMethodAccessory(widget.method, name, value: value);
      }
    }
    setState(() {
      _touched.clear();
      _values.clear();
    });
  }

  void _logLadderRung(String name) {
    final rung = trainingState.nextLadderAccessoryRung(name);
    trainingState.logMethodAccessory(widget.method, name, value: rung);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: trainingState,
      builder: (context, _) {
        final names = trainingState.getCalisthenicsAccessories(widget.method);
        if (names.isEmpty) {
          return Text(
            'No accessories configured. Add them in Settings → Calisthenics Accessories.',
            style: TextStyle(fontSize: 12, color: AppTheme.mutedText(context)),
          );
        }
        final logs = trainingState.methodAccessoryLogs(widget.method);
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Accessory Progress',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 10),
                ...names.map((name) => MethodLiftProgressRow(
                      label: name,
                      current: trainingState.methodAccessoryTotal(
                          widget.method, name),
                      target: TrainingState.defaultAccessoryValue(name),
                      unit: _isSeconds(name) ? 's' : 'reps',
                    )),
                ...names.map((name) {
                  if (widget.method == DailyMethod.ladder &&
                      trainingState.isLadderStyleAccessory(name)) {
                    final nextRung =
                        trainingState.nextLadderAccessoryRung(name);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '$name ladder: next rung $nextRung',
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _logLadderRung(name),
                            icon: const Icon(Icons.add, size: 16),
                            label: Text('Log Rung $nextRung'),
                          ),
                        ],
                      ),
                    );
                  }
                  return MethodLiftCounterRow(
                    label: name,
                    value: _valueFor(name),
                    unit: _isSeconds(name) ? 's' : 'reps',
                    step: _isSeconds(name) ? 5 : 1,
                    onChanged: (next) => setState(() {
                      _values[name] = next;
                      _touched.add(name);
                    }),
                  );
                }),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _touched.isEmpty ? null : _logSet,
                    icon: const Icon(Icons.add_task),
                    label: const Text('Log Accessory Set'),
                  ),
                ),
                if (logs.isNotEmpty) ...[
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Accessory sets (${logs.length})',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      TextButton(
                        onPressed: () =>
                            trainingState.clearMethodAccessories(widget.method),
                        child: Text('Clear All',
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error)),
                      ),
                    ],
                  ),
                  ...logs.asMap().entries.map((entry) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                            '${entry.value.name} · ${entry.value.formattedValue}'),
                        trailing: IconButton(
                          icon: Icon(Icons.delete_outline,
                              color: AppTheme.mutedText(context)),
                          onPressed: () =>
                              trainingState.removeMethodAccessoryLog(
                                  widget.method, entry.key),
                        ),
                      )),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
