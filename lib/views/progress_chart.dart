import 'dart:math' as math;

import 'package:flutter/material.dart';

class ProgressChart extends StatelessWidget {
  final String title;
  final String unit;
  final Color color;
  final List<double> values;
  final String firstLabel;
  final String lastLabel;

  const ProgressChart({
    super.key,
    required this.title,
    required this.unit,
    required this.color,
    required this.values,
    required this.firstLabel,
    required this.lastLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        if (values.isEmpty)
          const SizedBox(
            height: 100,
            child: Center(child: Text('Ainda não há registros deste exercício.')),
          )
        else
          SizedBox(
            height: 150,
            width: double.infinity,
            child: CustomPaint(
              painter: _ProgressChartPainter(
                values: values,
                firstLabel: firstLabel,
                lastLabel: lastLabel,
                unit: unit,
                color: color,
                gridColor: Theme.of(context).dividerColor,
                textColor: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

class _ProgressChartPainter extends CustomPainter {
  final List<double> values;
  final String firstLabel;
  final String lastLabel;
  final String unit;
  final Color color;
  final Color gridColor;
  final Color textColor;

  const _ProgressChartPainter({
    required this.values,
    required this.firstLabel,
    required this.lastLabel,
    required this.unit,
    required this.color,
    required this.gridColor,
    required this.textColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    const left = 44.0;
    const right = 12.0;
    const top = 12.0;
    const bottom = 26.0;
    final chart = Rect.fromLTRB(
      left,
      top,
      size.width - right,
      size.height - bottom,
    );
    if (chart.width <= 0 || chart.height <= 0) return;

    final minimum = values.reduce(math.min);
    final maximum = values.reduce(math.max);
    final range = maximum - minimum;
    final padding = range == 0 ? math.max(maximum.abs() * 0.1, 1) : range * 0.15;
    final lower = math.max(0, minimum - padding);
    final upper = maximum + padding;
    final visibleRange = math.max(upper - lower, 1);
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final pointPaint = Paint()..color = color;

    for (var index = 0; index < 4; index++) {
      final fraction = index / 3;
      final y = chart.top + chart.height * fraction;
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), gridPaint);
      final value = upper - visibleRange * fraction;
      _drawLabel(
        canvas,
        '${value.toStringAsFixed(value % 1 == 0 ? 0 : 1)}$unit',
        Offset(0, y - 7),
        maxWidth: left - 6,
        alignRight: true,
      );
    }

    final path = Path();
    final points = <Offset>[];
    for (var index = 0; index < values.length; index++) {
      final x = values.length == 1
          ? chart.center.dx
          : chart.left + chart.width * index / (values.length - 1);
      final y = chart.bottom - (values[index] - lower) / visibleRange * chart.height;
      final point = Offset(x, y);
      points.add(point);
      if (index == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, linePaint);
    for (final point in points) {
      canvas.drawCircle(point, 3.5, pointPaint);
    }

    _drawLabel(canvas, firstLabel, Offset(chart.left, chart.bottom + 5));
    if (lastLabel != firstLabel) {
      _drawLabel(
        canvas,
        lastLabel,
        Offset(chart.right, chart.bottom + 5),
        alignRight: true,
      );
    }
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset offset, {
    double maxWidth = 100,
    bool alignRight = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: textColor, fontSize: 10),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    final x = alignRight ? offset.dx - painter.width : offset.dx;
    painter.paint(canvas, Offset(x, offset.dy));
  }

  @override
  bool shouldRepaint(covariant _ProgressChartPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.firstLabel != firstLabel ||
        oldDelegate.lastLabel != lastLabel ||
        oldDelegate.unit != unit ||
        oldDelegate.color != color ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.textColor != textColor;
  }
}
