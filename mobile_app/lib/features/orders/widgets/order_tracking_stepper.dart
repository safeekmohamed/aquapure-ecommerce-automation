import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

/// 3-step live order progress stepper: Placed -> Dispatched -> Delivered.
class OrderTrackingStepper extends StatelessWidget {
  final int currentStep;

  const OrderTrackingStepper({super.key, required this.currentStep});

  static const List<({String label, IconData icon})> _steps = [
    (label: 'Placed', icon: Icons.receipt_long_rounded),
    (label: 'Dispatched', icon: Icons.local_shipping_rounded),
    (label: 'Delivered', icon: Icons.verified_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = isDark ? AppTheme.aquaMint : AppTheme.aquaPrimary;
    final inactiveColor = (isDark ? Colors.white : Colors.black)
        .withValues(alpha: 0.22);

    return Row(
      children: List.generate(_steps.length * 2 - 1, (idx) {
        if (idx.isOdd) {
          final stepLeft = idx ~/ 2;
          final completed = currentStep > stepLeft;
          return Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 3,
              margin: const EdgeInsets.only(bottom: 18),
              decoration: BoxDecoration(
                color: completed ? activeColor : inactiveColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          );
        }

        final stepIndex = idx ~/ 2;
        final step = _steps[stepIndex];
        final isReached = currentStep >= stepIndex;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isReached
                    ? activeColor
                    : inactiveColor.withValues(alpha: 0.14),
                border: Border.all(
                  color: isReached ? activeColor : inactiveColor,
                  width: 1.5,
                ),
              ),
              child: Icon(
                step.icon,
                size: 16,
                color: isReached
                    ? (isDark ? const Color(0xFF031926) : Colors.white)
                    : (isDark ? Colors.white54 : Colors.black45),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              step.label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: isReached ? FontWeight.w700 : FontWeight.w500,
                    color: isReached ? activeColor : null,
                  ),
            ),
          ],
        );
      }),
    );
  }
}
