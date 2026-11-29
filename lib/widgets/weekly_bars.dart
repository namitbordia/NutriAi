import 'dart:math';
import 'package:flutter/material.dart';

/// Very simple bar chart (no chart library needed).
/// Shows one bar per day and a line for the daily target.
class WeeklyBars extends StatelessWidget {
  final List<double> values;
  final List<String> labels;
  final double target;

  const WeeklyBars({
    super.key,
    required this.values,
    required this.labels,
    required this.target,
  });

  @override
  Widget build(BuildContext context) {
    const chartHeight = 120.0;
    final maxValue = max(values.fold<double>(0, max), target) * 1.1;

    return Column(
      children: [
        SizedBox(
          height: chartHeight,
          child: Stack(
            children: [
              // target line
              Positioned(
                left: 0,
                right: 0,
                bottom: target / maxValue * chartHeight,
                child: Container(height: 1.5, color: Colors.grey.shade500),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final v in values)
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          width: 22,
                          height: max(v / maxValue * chartHeight, 2.0),
                          decoration: BoxDecoration(
                            color: v > target
                                ? Colors.orange.shade600
                                : Colors.green.shade600,
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final l in labels)
              Expanded(
                child: Center(
                  child: Text(l,
                      style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
