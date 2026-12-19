import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/monitoring_models.dart';

final _currencyFormat = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);
final _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

String formatRupiah(double value) => _currencyFormat.format(value);

String formatSaleDate(DateTime? date) =>
    date == null ? '-' : _dateFormat.format(date);

class MetricCard extends StatelessWidget {
  const MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    this.caption,
    super.key,
  });

  final String title;
  final String value;
  final IconData icon;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(icon, color: theme.colorScheme.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.labelMedium),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  if (caption != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      caption!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                emptyMessage == null
                    ? Icons.cloud_off_outlined
                    : Icons.inbox_outlined,
                size: 44,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              Text(
                emptyMessage ?? 'Data tidak dapat dimuat.',
                textAlign: TextAlign.center,
              ),
              if (emptyMessage == null) ...[
                const SizedBox(height: 8),
                Text(
                  '$error',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba lagi'),
                ),
              ],
            ],
          ),
        ),
      );
}

class ProductTile extends StatelessWidget {
  const ProductTile({required this.product, super.key});

  final OwnerProduct product;

  @override
  Widget build(BuildContext context) {
    final low = product.isLowStock;
    final theme = Theme.of(context);
    final unit = product.unit == null ? '' : ' ${product.unit}';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: low
                    ? theme.colorScheme.errorContainer
                    : theme.colorScheme.primaryContainer,
                child: Icon(
                  Icons.medication_outlined,
                  color:
                      low ? theme.colorScheme.error : theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      key: const ValueKey('owner-product-name'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Kode: ${product.productCode}',
                      key: const ValueKey('owner-product-code'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Batas minimum: ${_quantity(product.minimumStock)}$unit',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  low
                      ? 'Stok ${_quantity(product.stock)}$unit · Rendah'
                      : 'Stok ${_quantity(product.stock)}$unit',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: low ? theme.colorScheme.error : null,
                  ),
                ),
              ),
            ],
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
  Widget build(BuildContext context) => ListTile(
        leading: const CircleAvatar(
          child: Icon(Icons.receipt_long_outlined),
        ),
        title: Text(
          sale.invoiceNumber,
          key: const ValueKey('owner-sale-invoice'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${formatSaleDate(sale.createdAt)} · ${sale.items.length} item'
          '${sale.items.length == 1 ? '' : 's'}',
        ),
        trailing: SizedBox(
          width: 108,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatRupiah(sale.totalAmount),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                sale.paymentMethod,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
              ),
            ],
          ),
        ),
        onTap: onTap,
      );
}

class LoadingBody extends StatelessWidget {
  const LoadingBody({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}
