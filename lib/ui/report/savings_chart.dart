import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../domain/energy/savings_results.dart';
import '../format.dart';

/// Daily savings as bars, with the best day highlighted.
class SavingsChart extends StatelessWidget {
  const SavingsChart({super.key, required this.days, required this.best});

  final List<DailySavings> days;
  final DailySavings best;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Daily savings chart. Best day ${dayMonth(best.day)} with ${euro(best.savingsEur)}.',
      child: AspectRatio(
        aspectRatio: 2,
        child: CustomPaint(
          painter: _BarsPainter(
            days: days,
            best: best,
            barColor: scheme.primary.withValues(alpha: 0.35),
            bestColor: scheme.tertiary,
            labelStyle: Theme.of(
              context,
            ).textTheme.labelSmall!.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({
    required this.days,
    required this.best,
    required this.barColor,
    required this.bestColor,
    required this.labelStyle,
  });

  final List<DailySavings> days;
  final DailySavings best;
  final Color barColor;
  final Color bestColor;
  final TextStyle labelStyle;

  static const _labelHeight = 18.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty) return;
    final chartHeight = size.height - _labelHeight;
    final maxValue = days.map((d) => d.savingsEur).reduce(max);
    final slot = size.width / days.length;
    final barWidth = slot * 0.7;

    for (var i = 0; i < days.length; i++) {
      final day = days[i];
      final isBest = day.day == best.day;
      final height = maxValue <= 0 ? 0.0 : max(0.0, day.savingsEur) / maxValue * chartHeight;
      final left = i * slot + (slot - barWidth) / 2;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(left, chartHeight - height, barWidth, height),
          topLeft: const Radius.circular(3),
          topRight: const Radius.circular(3),
        ),
        Paint()..color = isBest ? bestColor : barColor,
      );

      final showLabel = isBest || i == 0 || i == days.length - 1;
      if (showLabel) {
        _drawLabel(canvas, '${day.day.day}', Offset(left + barWidth / 2, chartHeight + 4));
      }
    }
  }

  void _drawLabel(Canvas canvas, String text, Offset topCentre) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: labelStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, topCentre - Offset(painter.width / 2, 0));
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.days != days ||
      old.best != best ||
      old.barColor != barColor ||
      old.bestColor != bestColor;
}
