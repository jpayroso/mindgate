import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_colors.dart';

class ChoiceGrid extends StatelessWidget {
  const ChoiceGrid({
    super.key,
    required this.choices,
    required this.selected,
    required this.onSelect,
    this.disabled = false,
    this.correctIndex,
  });

  final List<String> choices;
  final int? selected;
  final ValueChanged<int> onSelect;
  final bool disabled;

  /// When non-null, the tile at this index is highlighted green and the
  /// others dim. Used to reveal the correct answer after submission.
  final int? correctIndex;

  @override
  Widget build(BuildContext context) {
    final columns = choices.length > 2 ? 2 : 1;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: columns == 2 ? 2.1 : 5,
      ),
      itemCount: choices.length,
      itemBuilder: (context, i) {
        final isSelected = selected == i;
        final isReveal = correctIndex != null;
        final isCorrect = isReveal && correctIndex == i;
        final isWrong = isReveal && isSelected && !isCorrect;

        Color border;
        Color fill;
        Color text;
        if (isCorrect) {
          border = AppColors.success;
          fill = AppColors.success.withValues(alpha: 0.15);
          text = AppColors.textPrimary;
        } else if (isWrong) {
          border = AppColors.error;
          fill = AppColors.error.withValues(alpha: 0.15);
          text = AppColors.textPrimary;
        } else if (isSelected) {
          border = AppColors.primary;
          fill = AppColors.primary.withValues(alpha: 0.12);
          text = AppColors.textPrimary;
        } else {
          border = AppColors.divider;
          fill = AppColors.surfaceElevated;
          text = AppColors.textPrimary;
        }

        return GestureDetector(
          onTap: disabled
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onSelect(i);
                },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border, width: isSelected ? 2 : 1),
            ),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              choices[i],
              textAlign: TextAlign.center,
              style: TextStyle(
                color: text,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        )
            .animate(delay: (i * 60).ms)
            .fadeIn(duration: 200.ms)
            .slideY(begin: 0.1, end: 0);
      },
    );
  }
}
