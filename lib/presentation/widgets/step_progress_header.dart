import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Mobbin-inspired multi-step progress header with animated step bars.
class StepProgressHeader extends StatelessWidget {
  const StepProgressHeader({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.title,
    required this.subtitle,
  });

  final int currentStep;
  final int totalSteps;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List.generate(totalSteps, (index) {
            final isCompletedOrCurrent = index < currentStep;
            final isCurrent = index == currentStep - 1;
            final trackColor =
                colorScheme.outlineVariant.withValues(alpha: 0.45);

            return Expanded(
              child: Container(
                height: 5,
                margin: EdgeInsets.only(
                  right: index == totalSteps - 1 ? 0 : AppSpacing.sm,
                ),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: trackColor,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: isCurrent ? 0.0 : (isCompletedOrCurrent ? 1.0 : 0.0),
                    end: isCompletedOrCurrent ? 1.0 : 0.0,
                  ),
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                  builder: (context, fillFactor, _) {
                    return FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: fillFactor,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colorScheme.primary,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Step $currentStep of $totalSteps',
          style: theme.textTheme.labelMedium?.copyWith(
            color: colorScheme.primary,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          subtitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}
