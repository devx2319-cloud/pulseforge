import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class CalorieRingChart extends StatelessWidget {
  final int consumed;
  final int goal;
  final int burned;
  final double size;

  const CalorieRingChart({
    super.key,
    required this.consumed,
    required this.goal,
    this.burned = 0,
    this.size = 148,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveGoal = math.max(goal + burned, 1);
    final progress = (consumed / effectiveGoal).clamp(0.0, 1.0);
    final remaining = (goal + burned) - consumed;
    final accent = remaining >= 0 ? AppColors.accentFor(context) : AppColors.coral;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(
              progress: progress,
              color: accent,
              trackColor: AppColors.borderFor(context),
              strokeWidth: 12,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                remaining >= 0 ? '$remaining' : '${remaining.abs()}',
                style: TextStyle(
                  fontSize: size * 0.19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              Text(
                remaining >= 0 ? 'kcal left' : 'kcal over',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedText(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  _RingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final arcPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

class MacroProgressBar extends StatelessWidget {
  final String label;
  final double current;
  final int goal;
  final Color color;
  final String unit;

  const MacroProgressBar({
    super.key,
    required this.label,
    required this.current,
    required this.goal,
    required this.color,
    this.unit = 'g',
  });

  @override
  Widget build(BuildContext context) {
    final ratio = goal > 0 ? (current / goal).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
            Text(
              '${current.round()} / $goal$unit',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.mutedText(context),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            backgroundColor: AppColors.borderFor(context),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class TrendLineChart extends StatelessWidget {
  final List<({String label, double value})> points;
  final Color lineColor;
  final String unitSuffix;
  final double height;

  const TrendLineChart({
    super.key,
    required this.points,
    required this.lineColor,
    this.unitSuffix = '',
    this.height = 180,
  });

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'Log at least 1 entry to see your trend',
            style: TextStyle(color: AppColors.mutedText(context), fontSize: 13),
          ),
        ),
      );
    }

    return SizedBox(
      height: height,
      child: CustomPaint(
        size: Size.infinite,
        painter: _TrendLinePainter(
          points: points,
          lineColor: lineColor,
          gridColor: AppColors.borderFor(context),
          labelColor: AppColors.mutedText(context),
          unitSuffix: unitSuffix,
        ),
      ),
    );
  }
}

class _TrendLinePainter extends CustomPainter {
  final List<({String label, double value})> points;
  final Color lineColor;
  final Color gridColor;
  final Color labelColor;
  final String unitSuffix;

  _TrendLinePainter({
    required this.points,
    required this.lineColor,
    required this.gridColor,
    required this.labelColor,
    required this.unitSuffix,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 42.0;
    const rightPad = 14.0;
    const topPad = 14.0;
    const bottomPad = 26.0;
    final chartW = math.max(size.width - leftPad - rightPad, 10.0);
    final chartH = math.max(size.height - topPad - bottomPad, 10.0);

    var minVal = points.map((p) => p.value).reduce(math.min);
    var maxVal = points.map((p) => p.value).reduce(math.max);
    if ((maxVal - minVal).abs() < 0.5) {
      minVal -= 1;
      maxVal += 1;
    } else {
      final pad = (maxVal - minVal) * 0.15;
      minVal -= pad;
      maxVal += pad;
    }
    final range = maxVal - minVal;

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.7)
      ..strokeWidth = 1;

    final textStyle = TextStyle(color: labelColor, fontSize: 10.5, fontWeight: FontWeight.w500);
    for (var i = 0; i <= 3; i++) {
      final y = topPad + (chartH / 3) * i;
      canvas.drawLine(Offset(leftPad, y), Offset(leftPad + chartW, y), gridPaint);
      final val = maxVal - (range / 3) * i;
      final tp = TextPainter(
        text: TextSpan(text: '${val.toStringAsFixed(val >= 100 ? 0 : 1)}$unitSuffix', style: textStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    final coords = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final x = points.length == 1
          ? leftPad + chartW / 2
          : leftPad + (chartW * i) / (points.length - 1);
      final y = topPad + chartH * (1 - ((points[i].value - minVal) / range));
      coords.add(Offset(x, y));
    }

    if (coords.length >= 2) {
      final linePath = Path()..moveTo(coords.first.dx, coords.first.dy);
      final fillPath = Path()..moveTo(coords.first.dx, topPad + chartH);
      fillPath.lineTo(coords.first.dx, coords.first.dy);
      for (var i = 1; i < coords.length; i++) {
        linePath.lineTo(coords[i].dx, coords[i].dy);
        fillPath.lineTo(coords[i].dx, coords[i].dy);
      }
      fillPath.lineTo(coords.last.dx, topPad + chartH);
      fillPath.close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            lineColor.withValues(alpha: 0.28),
            lineColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(leftPad, topPad, chartW, chartH));
      canvas.drawPath(fillPath, fillPaint);

      final linePaint = Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(linePath, linePaint);
    }

    final dotPaint = Paint()..color = lineColor;
    final holePaint = Paint()..color = const Color(0xFF10161F);
    for (final c in coords) {
      canvas.drawCircle(c, 4.5, dotPaint);
      canvas.drawCircle(c, 2.0, holePaint);
    }

    // X-axis labels (first, middle, last or all if <= 6)
    final step = points.length <= 6 ? 1 : (points.length / 4).ceil();
    for (var i = 0; i < points.length; i++) {
      if (i == 0 || i == points.length - 1 || i % step == 0) {
        final tp = TextPainter(
          text: TextSpan(text: points[i].label, style: textStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        final dx = (coords[i].dx - tp.width / 2).clamp(leftPad - 4, size.width - tp.width);
        tp.paint(canvas, Offset(dx, topPad + chartH + 8));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TrendLinePainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.lineColor != lineColor;
}

class WeeklyBarChart extends StatelessWidget {
  final List<({String label, double value})> bars;
  final Color barColor;
  final double? targetLine;
  final double height;
  final String Function(double)? valueFormatter;

  const WeeklyBarChart({
    super.key,
    required this.bars,
    required this.barColor,
    this.targetLine,
    this.height = 150,
    this.valueFormatter,
  });

  @override
  Widget build(BuildContext context) {
    final maxRaw = bars.isEmpty ? 1.0 : bars.map((b) => b.value).reduce(math.max);
    final maxVal = math.max(maxRaw, math.max(targetLine ?? 0, 1.0)) * 1.15;

    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: bars.map((b) {
          final ratio = (b.value / maxVal).clamp(0.0, 1.0);
          final labelVal = valueFormatter != null
              ? valueFormatter!(b.value)
              : (b.value > 0 ? b.value.toStringAsFixed(0) : '');
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (b.value > 0)
                    Text(
                      labelVal,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.mutedText(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        heightFactor: math.max(ratio, b.value > 0 ? 0.08 : 0.04),
                        widthFactor: 0.72,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: b.value > 0
                                ? barColor
                                : AppColors.borderFor(context),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    b.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.mutedText(context),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class StatMiniCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? subtitle;
  final VoidCallback? onTap;

  const StatMiniCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardFor(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderFor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mutedText(context),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: TextStyle(
                fontSize: 11.5,
                color: AppColors.mutedText(context),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: content,
    );
  }
}
