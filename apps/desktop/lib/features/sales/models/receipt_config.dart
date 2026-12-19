class ReceiptConfig {
  const ReceiptConfig({
    this.pharmacyName = 'Apotek Arrahmanfarma',
    this.address,
    this.phone,
    this.footerNote = 'Terima kasih atas kunjungan Anda',
  });

  final String pharmacyName;
  final String? address;
  final String? phone;
  final String footerNote;
}
