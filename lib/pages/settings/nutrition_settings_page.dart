import 'package:flutter/material.dart';
import 'package:greyskull_lp/pages/settings/settings_save.dart';
import 'package:greyskull_lp/models/training_state.dart';
import 'package:greyskull_lp/pages/settings/settings_common.dart';
import 'package:greyskull_lp/ui/gs_widgets.dart';

/// Daily food targets, kept apart from training settings.
class NutritionSettingsPage extends StatelessWidget {
  const NutritionSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SettingsPageScaffold(
      title: 'Nutrition',
      body: AnimatedBuilder(
        animation: trainingState,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: <Widget>[
              const SettingsSectionTitle('Daily Food Targets'),
              GsCard(
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                child: Column(
                  children: <Widget>[
                    SettingsTargetAdjuster(
                      label: 'Daily protein target',
                      value: trainingState.dailyProteinTarget,
                      onDecrease: () => trainingState.setDailyProteinTarget(
                          trainingState.dailyProteinTarget - 5),
                      onIncrease: () => trainingState.setDailyProteinTarget(
                          trainingState.dailyProteinTarget + 5),
                      unit: 'g',
                    ),
                    SettingsTargetAdjuster(
                      label: 'Daily calorie target',
                      value: trainingState.dailyCalorieTarget,
                      onDecrease: () => trainingState.setDailyCalorieTarget(
                          trainingState.dailyCalorieTarget - 50),
                      onIncrease: () => trainingState.setDailyCalorieTarget(
                          trainingState.dailyCalorieTarget + 50),
                      unit: 'kcal',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SegmentedButton<NutritionMode>(
                segments: NutritionMode.values
                    .map(
                      (mode) => ButtonSegment<NutritionMode>(
                        value: mode,
                        label: Text(TrainingState.nutritionModeLabel(mode)),
                      ),
                    )
                    .toList(),
                selected: <NutritionMode>{trainingState.nutritionMode},
                onSelectionChanged: (selection) {
                  trainingState.setNutritionMode(selection.first);
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
