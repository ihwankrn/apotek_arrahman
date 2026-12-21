import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/monitoring_models.dart';

class OwnerColors {
  OwnerColors._();

  static const Color blueDark = Color(0xFF0A43A8);
  static const Color blue = Color(0xFF0E56C6);
  static const Color blueLight = Color(0xFF2B7CE9);
  static const Color canvas = Color(0xFFF3F6FC);
  static const Color border = Color(0xFFE5ECF6);
  static const Color textDark = Color(0xFF14213D);
  static const Color textMuted = Color(0xFF64748B);

  static const Color green = Color(0xFF16A34A);
  static const Color greenSoft = Color(0xFFE6F7EC);
  static const Color amber = Color(0xFFD97706);
  static const Color amberSoft = Color(0xFFFFF4E0);
  static const Color red = Color(0xFFDC2626);
  static const Color redSoft = Color(0xFFFEECEC);
  static const Color purple = Color(0xFF7C3AED);
  static const Color purpleSoft = Color(0xFFF2ECFE);
  static const Color blueSoft = Color(0xFFE8F1FE);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [blueDark, blue, blueLight],
  );
}

final _currencyFormat = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);
final _dateFormat = DateFormat('dd/MM/yyyy • HH:mm');

String formatRupiah(double value) => _currencyFormat.format(value);

String formatSaleDate(DateTime? date) =>
    date == null ? '-' : _dateFormat.format(date);

class OwnerCard extends StatelessWidget {
  const OwnerCard({
    required this.child,
    this.padding = EdgeInsets.zero,
    this.borderRadius = 18,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: OwnerColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0E56C6),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

class MetricCard extends StatelessWidget {
  const MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    this.caption,
    this.accentColor = OwnerColors.blue,
    this.softBgColor = OwnerColors.blueSoft,
    this.compact = false,
    super.key,
  });

  final String title;
  final String value;
  final IconData icon;
  final String? caption;
  final Color accentColor;
  final Color softBgColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return OwnerCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: softBgColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: accentColor, size: 22),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: OwnerColors.textMuted,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: OwnerColors.textDark,
              ),
            ),
            if (caption != null) ...[
              const SizedBox(height: 2),
              Text(
                caption!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: accentColor,
                ),
              ),
            ],
          ],
        ),
      );
    }

    return OwnerCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: softBgColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: accentColor, size: 23),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: OwnerColors.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: OwnerColors.textDark,
                  ),
                ),
                if (caption != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    caption!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: accentColor,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AsyncStateView extends StatelessWidget {
  const AsyncStateView({
    required this.error,
    required this.onRetry,
    this.emptyMessage,
    super.key,
  });

  final Object error;
  final VoidCallback onRetry;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: OwnerCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: emptyMessage == null
                        ? OwnerColors.redSoft
                        : OwnerColors.blueSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    emptyMessage == null
                        ? Icons.cloud_off_rounded
                        : Icons.inbox_rounded,
                    size: 28,
                    color: emptyMessage == null
                        ? OwnerColors.red
                        : OwnerColors.blue,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  emptyMessage ?? 'Data tidak dapat dimuat.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: OwnerColors.textDark,
                  ),
                ),
                if (emptyMessage == null) ...[
                  const SizedBox(height: 6),
                  Text(
                    '$error',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: OwnerColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Coba lagi'),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
}

class ProductTile extends StatelessWidget {
  const ProductTile({required this.product, super.key});

  final OwnerProduct product;

  @override
  Widget build(BuildContext context) {
    final outOfStock = product.stock <= 0;
    final low = product.isLowStock;
    final unit = product.unit == null ? '' : ' ${product.unit}';

    final Color badgeColor;
    final Color badgeBg;
    final String badgeText;
    if (outOfStock) {
      badgeColor = OwnerColors.red;
      badgeBg = OwnerColors.redSoft;
      badgeText = 'Stok Habis';
    } else if (low) {
      badgeColor = OwnerColors.amber;
      badgeBg = OwnerColors.amberSoft;
      badgeText = 'Stok Menipis';
    } else {
      badgeColor = OwnerColors.green;
      badgeBg = OwnerColors.greenSoft;
      badgeText = 'Stok Aman';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.medication_rounded, color: badgeColor, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        product.name,
                        key: const ValueKey('owner-product-name'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: OwnerColors.textDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badgeText,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: badgeColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  'Kode: ${product.productCode}',
                  key: const ValueKey('owner-product-code'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: OwnerColors.textMuted,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 2,
                  children: [
                    Text(
                      'Stok: ${_quantity(product.stock)}$unit',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: OwnerColors.textDark,
                      ),
                    ),
                    Text(
                      'Batas minimum: ${_quantity(product.minimumStock)}$unit',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: OwnerColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _quantity(double value) =>
      value == value.roundToDouble() ? value.toInt().toString() : '$value';
}

class SaleListTile extends StatelessWidget {
  const SaleListTile({
    required this.sale,
    required this.onTap,
    super.key,
  });

  final OwnerSale sale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: OwnerColors.blueSoft,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: OwnerColors.blue,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sale.invoiceNumber,
                      key: const ValueKey('owner-sale-invoice'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: OwnerColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${formatSaleDate(sale.createdAt)} · ${sale.items.length} item',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: OwnerColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: OwnerColors.blueSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      formatRupiah(sale.totalAmount),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: OwnerColors.blueDark,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    sale.paymentMethod,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: OwnerColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: OwnerColors.textMuted,
              ),
            ],
          ),
        ),
      );
}

class PaymentDonutChart extends StatelessWidget {
  const PaymentDonutChart({
    required this.values,
    required this.colors,
    this.size = 112,
    super.key,
  });

  final List<double> values;
  final List<Color> colors;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DonutChartPainter(values: values, colors: colors),
      ),
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  _DonutChartPainter({required this.values, required this.colors});

  final List<double> values;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (sum, v) => sum + (v > 0 ? v : 0));
    final stroke = size.width * 0.2;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    if (total <= 0) {
      paint.color = const Color(0xFFE2E8F0);
      canvas.drawArc(rect, 0, math.pi * 2, false, paint);
      return;
    }

    var startAngle = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final value = values[i];
      if (value <= 0) continue;
      final sweep = (value / total) * math.pi * 2;
      paint.color = colors[i % colors.length];
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.colors != colors;
}

class LoadingBody extends StatelessWidget {
  const LoadingBody({super.key});

  @override
  Widget build(BuildContext context) => const Center(
        child: CircularProgressIndicator(color: OwnerColors.blue),
      );
}
