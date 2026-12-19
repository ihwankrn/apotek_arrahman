import 'package:flutter/material.dart';

import '../data/monitoring_repository.dart';
import '../models/monitoring_models.dart';
import 'monitoring_widgets.dart';

class SaleDetailScreen extends StatefulWidget {
  const SaleDetailScreen({
    required this.repository,
    required this.saleId,
    super.key,
  });

  final OwnerMonitoringGateway repository;
  final String saleId;

  @override
  State<SaleDetailScreen> createState() => _SaleDetailScreenState();
}

class _SaleDetailScreenState extends State<SaleDetailScreen> {
  late Future<OwnerSale> _sale;

  @override
  void initState() {
    super.initState();
    _sale = widget.repository.saleDetail(widget.saleId);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Detail Transaksi')),
        body: FutureBuilder<OwnerSale>(
          future: _sale,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LoadingBody();
            }
            if (snapshot.hasError) {
              return AsyncStateView(
                error: snapshot.error!,
                onRetry: () => setState(
                  () => _sale = widget.repository.saleDetail(widget.saleId),
                ),
              );
            }
            final sale = snapshot.data!;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sale.invoiceNumber,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        _DetailLine(
                          label: 'Tanggal',
                          value: formatSaleDate(sale.createdAt),
                        ),
                        _DetailLine(
                          label: 'Kasir',
                          value: sale.cashier ?? '-',
                        ),
                        _DetailLine(
                          label: 'Pelanggan',
                          value: sale.customerName ?? 'Umum',
                        ),
                        _DetailLine(
                          label: 'Metode pembayaran',
                          value: sale.paymentMethod,
                        ),
                        _DetailLine(label: 'Status', value: sale.status),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Barang',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      for (final item in sale.items)
                        ListTile(
                          title: Text(item.productName),
                          subtitle: Text(
                            '${item.quantity} × ${formatRupiah(item.sellingPrice)}',
                          ),
                          trailing: Text(
                            formatRupiah(item.subtotal),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _DetailLine(
                          label: 'Total',
                          value: formatRupiah(sale.totalAmount),
                          emphasized: true,
                        ),
                        _DetailLine(
                          label: 'Dibayar',
                          value: formatRupiah(sale.paidAmount),
                        ),
                        _DetailLine(
                          label: 'Kembalian',
                          value: formatRupiah(sale.changeAmount),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: emphasized
                    ? const TextStyle(fontWeight: FontWeight.w700)
                    : null,
              ),
            ),
          ],
        ),
      );
}
