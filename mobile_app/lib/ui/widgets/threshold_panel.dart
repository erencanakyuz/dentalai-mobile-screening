import 'package:dental_ai_mobile/domain/model_constants.dart';
import 'package:flutter/material.dart';

class ThresholdPanel extends StatelessWidget {
  const ThresholdPanel({
    super.key,
    required this.threshold,
    required this.onChanged,
  });

  final double threshold;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final selectedPreset = ModelConstants.thresholdPresets
        .where((value) => (value - threshold).abs() < 0.001)
        .toSet();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Threshold', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          SegmentedButton<double>(
            segments: ModelConstants.thresholdPresets
                .map(
                  (value) => ButtonSegment<double>(
                    value: value,
                    label: Text(value.toStringAsFixed(1)),
                  ),
                )
                .toList(),
            selected: selectedPreset,
            onSelectionChanged: (values) => onChanged(values.first),
          ),
        ],
      ),
    );
  }
}
