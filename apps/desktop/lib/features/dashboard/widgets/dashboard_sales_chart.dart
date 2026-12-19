import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../dashboard_formatters.dart';
import '../data/dashboard_mock_data.dart';
import 'dashboard_panel.dart';

class DashboardSalesChart extends StatefulWidget {
  const DashboardSalesChart({
    required this.points,
    super.key,
  });

  final List<DashboardSalesPoint> points;

  @override
  State<DashboardSalesChart> createState() => _DashboardSalesChartState();
}

class _DashboardSalesChartState extends State<DashboardSalesChart> {
  int _selectedIndex = 0;

  @override
  void didUpdateWidget(covariant DashboardSalesChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.points.isNotEmpty && _selectedIndex >= widget.points.length) {
      _selectedIndex = widget.points.length - 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.points.isEmpty) {
      return const DashboardPanel(
        title: 'Penjualan 7 Hari Terakhir',
        subtitle: 'Ringkasan omzet harian',
        child: SizedBox(
          height: 180,
          child: Center(child: Text('Belum ada data penjualan.')),
        ),
      );
    }

    final selectedPoint = widget.points[_selectedIndex];
    return DashboardPanel(
      title: 'Penjualan 7 Hari Terakhir',
      subtitle: 'Performa omzet harian',
      trailing: const DashboardStatusBadge(
        label: '7 HARI',
        color: AppColors.primary,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatCompactDashboardCurrency(selectedPoint.amount),
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      formatDashboardDate(selectedPoint.date),
                      style: const TextStyle(
                        color: AppColors.textHint,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Row(
                children: [
                  Icon(Icons.circle, size: 8, color: AppColors.accent),
                  SizedBox(width: 6),
                  Text(
                    'Omzet',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) {
                  const leftInset = 48.0;
                  const rightInset = 12.0;
                  final plotWidth =
                      constraints.maxWidth - leftInset - rightInset;
                  final chartX = (details.localPosition.dx - leftInset)
                      .clamp(0.0, plotWidth);
                  final index =
                      (chartX / plotWidth * (widget.points.length - 1))
                          .round()
                          .clamp(0, widget.points.length - 1)
                          .toInt();
                  setState(() => _selectedIndex = index);
                },
                child: CustomPaint(
                  size: Size(constraints.maxWidth, 172),
                  painter: _SalesChartPainter(
                    points: widget.points,
                    selectedIndex: _selectedIndex,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final point in widget.points)
                Expanded(
                  child: Text(
                    '${_weekdayShort(point.date.weekday)} ${point.date.day}',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: point == selectedPoint
                          ? AppColors.primary
                          : AppColors.textHint,
                      fontSize: 10,
                      fontWeight: point == selectedPoint
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SalesChartPainter extends CustomPainter {
  const _SalesChartPainter({
    required this.points,
    required this.selectedIndex,
  });

  final List<DashboardSalesPoint> points;
  final int selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    const leftInset = 48.0;
    const rightInset = 12.0;
    const topInset = 12.0;
    const bottomInset = 12.0;
    final plotWidth = size.width - leftInset - rightInset;
    final plotHeight = size.height - topInset - bottomInset;
    final rawMax = points
        .map((point) => point.amount)
        .reduce((left, right) => left > right ? left : right)
        .toDouble();
    final maxAmount = rawMax > 0 ? rawMax * 1.15 : 1.0;

    for (var line = 0; line < 4; line++) {
      final ratio = line / 3;
      final y = topInset + plotHeight * ratio;
      final value = maxAmount * (1 - ratio);
      final label = TextPainter(
        text: TextSpan(
          text: _formatAxisValue(value),
          style: const TextStyle(
            color: AppColors.textHint,
            fontSize: 9,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: leftInset - 5);
      label.paint(canvas, Offset(0, y - label.height / 2));
      canvas.drawLine(
        Offset(leftInset, y),
        Offset(size.width - rightInset, y),
        Paint()
          ..color = const Color(0xFFE9EEF3)
          ..strokeWidth = 1,
      );
    }

    final linePath = Path();
    final fillPath = Path();
    final pointsOnCanvas = <Offset>[];
    for (var index = 0; index < points.length; index++) {
      final x = leftInset + plotWidth * index / math.max(1, points.length - 1);
      final y = topInset + plotHeight * (1 - points[index].amount / maxAmount);
      final point = Offset(x, y);
      pointsOnCanvas.add(point);
      if (index == 0) {
        linePath.moveTo(x, y);
        fillPath
          ..moveTo(x, topInset + plotHeight)
          ..lineTo(x, y);
      } else {
        linePath.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    fillPath
      ..lineTo(pointsOnCanvas.last.dx, topInset + plotHeight)
      ..close();
    canvas.drawPath(
      fillPath,
      Paint()
        ..color = AppColors.accent.withValues(alpha: 0.08)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      linePath,
      Paint()
        ..color = AppColors.accent
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );

    for (var index = 0; index < pointsOnCanvas.length; index++) {
      final point = pointsOnCanvas[index];
      final isSelected = index == selectedIndex;
      canvas.drawCircle(
        point,
        isSelected ? 5 : 3.5,
        Paint()..color = AppColors.white,
      );
      canvas.drawCircle(
        point,
        isSelected ? 5 : 3.5,
        Paint()
          ..color = isSelected ? AppColors.primary : AppColors.accent
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SalesChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}

String _weekdayShort(int weekday) {
  const labels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  return labels[weekday - 1];
}

String _formatAxisValue(double amount) {
  final millions = amount / 1000000;
  final formatted = millions.toStringAsFixed(0);
  return 'Rp ${formatted}jt';
}
