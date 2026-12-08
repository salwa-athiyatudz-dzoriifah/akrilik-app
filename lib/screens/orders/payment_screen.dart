import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../database/database_helper.dart';

class PaymentScreen extends StatefulWidget {
  final Map<String, dynamic>? orderData;
  final dynamic product;

  final String? nama;
  final String? whatsapp;
  final String? alamat;
  final String? tanggal;
  final String? layanan;
  final String? catatan;

  final dynamic ongkir;
  final dynamic total;

  final int? durasiHari;
  final String? tanggalKembali;

  const PaymentScreen({
    super.key,
    this.orderData,
    this.product,
    this.nama,
    this.whatsapp,
    this.alamat,
    this.tanggal,
    this.layanan,
    this.catatan,
    this.ongkir,
    this.total,
    this.durasiHari,
    this.tanggalKembali,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final Color warnaUtama = const Color(0xFF5B7C99);
  final TextEditingController _dpController = TextEditingController();

  static const String nomorRekening = '640001048740533';
  static const String namaRekening = "Salwa 'Athiyatudz Dzoriifah";

  String paymentStatus = 'Lunas';
  String paymentMethod = 'Transfer Bank (BRI)';
  bool isSaving = false;

  final List<String> statusPembayaran = [
    'Belum Bayar',
    'DP (Uang Muka)',
    'Lunas',
  ];

  final List<String> semuaMetodePembayaran = [
    'QRIS Toko',
    'Transfer Bank (BRI)',
    'Tunai / Bayar di Tempat',
  ];

  int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  double _toDouble(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  String _formatRupiah(int nominal) {
    final angka = nominal.toString();
    final hasil = StringBuffer();

    for (int i = 0; i < angka.length; i++) {
      hasil.write(angka[i]);
      final sisa = angka.length - i - 1;

      if (sisa > 0 && sisa % 3 == 0) {
        hasil.write('.');
      }
    }

    return 'Rp${hasil.toString()}';
  }

  Map<String, dynamic> _mergedData() {
    final data = <String, dynamic>{...?widget.orderData};

    data['nama_pelanggan'] = widget.nama ?? data['nama_pelanggan'] ?? '';
    data['nama'] = widget.nama ?? data['nama'] ?? '';
    data['whatsapp'] = widget.whatsapp ?? data['whatsapp'] ?? '';
    data['alamat'] = widget.alamat ?? data['alamat'] ?? '';
    data['tanggal_pengiriman'] =
        widget.tanggal ?? data['tanggal_pengiriman'] ?? '';
    data['layanan'] = widget.layanan ?? data['layanan'] ?? '';
    data['catatan'] = widget.catatan ?? data['catatan'] ?? '';
    data['ongkir'] = _toInt(widget.ongkir ?? data['ongkir']);
    data['total'] = _toInt(widget.total ?? data['total']);
    data['durasi_hari'] = widget.durasiHari ?? data['durasi_hari'] ?? 1;
    data['tanggal_kembali'] = widget.tanggalKembali ?? data['tanggal_kembali'];

    final existingItems = data['items'];

    if (existingItems is! List || existingItems.isEmpty) {
      final product = widget.product;

      if (product is Map) {
        data['items'] = [
          {
            'id': product['id'] ?? product['product_id'],
            'product_id': product['id'] ?? product['product_id'],
            'nama_produk': product['name'] ?? product['nama'] ?? 'Produk',
            'name': product['name'] ?? product['nama'] ?? 'Produk',
            'kategori': product['category'] ?? product['kategori'] ?? '',
            'category': product['category'] ?? product['kategori'] ?? '',
            'type': product['type'] ?? product['jenis'] ?? '',
            'price': _toInt(product['price'] ?? product['harga']),
            'harga': _toInt(product['price'] ?? product['harga']),
            'quantity': _toInt(data['jumlah'] ?? 1),
            'jumlah': _toInt(data['jumlah'] ?? 1),
            'durasi_hari': widget.durasiHari ?? 1,
          },
        ];
      } else if (product != null) {
        try {
          data['items'] = [
            {
              'id': product.id,
              'product_id': product.id,
              'nama_produk': product.name,
              'name': product.name,
              'kategori': product.category,
              'category': product.category,
              'type': product.type,
              'price': _toInt(product.price),
              'harga': _toInt(product.price),
              'quantity': _toInt(data['jumlah'] ?? 1),
              'jumlah': _toInt(data['jumlah'] ?? 1),
              'durasi_hari': widget.durasiHari ?? 1,
            },
          ];
        } catch (_) {
          data['items'] = [];
        }
      } else {
        data['items'] = [];
      }
    }

    return data;
  }

  List<Map<String, dynamic>> _getOrderItems() {
    final items = _mergedData()['items'];

    if (items is! List) return [];

    return items
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  String get layananPesanan {
    return (widget.layanan ?? _mergedData()['layanan'] ?? '').toString();
  }

  bool get isPickup {
    final layanan = layananPesanan.toLowerCase();
    return layanan.contains('diambil di toko') ||
        layanan.contains('ambil di toko') ||
        layanan.contains('ambil sendiri');
  }

  List<String> get metodePembayaran {
    if (isPickup) return semuaMetodePembayaran;

    return semuaMetodePembayaran
        .where((method) => method != 'QRIS Toko')
        .toList();
  }

  bool get isRental {
    final items = _getOrderItems();

    if (items.any((item) {
      final type = (item['type'] ?? item['jenis'] ?? '').toString();
      return type.toLowerCase().contains('sewa');
    })) {
      return true;
    }

    final jenis = (_mergedData()['jenis_transaksi'] ?? '')
        .toString()
        .toLowerCase();

    return jenis.contains('sewa');
  }

  int get shippingCost {
    return _toInt(widget.ongkir ?? _mergedData()['ongkir']);
  }

  int get totalAmount {
    return _toInt(widget.total ?? _mergedData()['total']);
  }

  int get inputDpAmount {
    return _toInt(_dpController.text);
  }

  int get paidAmount {
    if (paymentStatus == 'Lunas') return totalAmount;
    if (paymentStatus == 'DP (Uang Muka)') return inputDpAmount;
    return 0;
  }

  int get remainingAmount {
    final sisa = totalAmount - paidAmount;
    return sisa < 0 ? 0 : sisa;
  }

  int _getItemQuantity(Map<String, dynamic> item) {
    return _toInt(item['quantity'] ?? item['jumlah'] ?? 1);
  }

  int _getItemPrice(Map<String, dynamic> item) {
    return _toInt(item['price'] ?? item['harga']);
  }

  int _getItemSubtotal(Map<String, dynamic> item) {
    final subtotal = _toInt(item['subtotal']);

    if (subtotal > 0) return subtotal;

    final harga = _getItemPrice(item);
    final jumlah = _getItemQuantity(item);

    if (isRental) {
      final durasi = _toInt(
        item['durasi_hari'] ?? _mergedData()['durasi_hari'] ?? 1,
      );
      return harga * (durasi <= 0 ? 1 : durasi);
    }

    return harga * jumlah;
  }

  String _getOrderName() {
    final items = _getOrderItems();

    if (items.isEmpty) return 'Produk';

    return items
        .map((item) {
          return (item['nama_produk'] ?? item['name'] ?? 'Produk').toString();
        })
        .join(', ');
  }

  String _getQuantity() {
    final items = _getOrderItems();

    if (items.isEmpty) {
      return (_mergedData()['jumlah'] ?? 1).toString();
    }

    if (isRental) {
      final durasi = _toInt(
        _mergedData()['durasi_hari'] ?? widget.durasiHari ?? 1,
      );
      return '$durasi hari';
    }

    final jumlah = items.fold<int>(
      0,
      (total, item) => total + _getItemQuantity(item),
    );

    return jumlah.toString();
  }

  String _getOrderMessage() {
    final items = _getOrderItems();
    final rincianProduk = <String>[];

    for (final item in items) {
      final nama = (item['nama_produk'] ?? item['name'] ?? 'Produk').toString();
      final harga = _getItemPrice(item);
      final jumlah = _getItemQuantity(item);
      final subtotal = _getItemSubtotal(item);

      if (isRental) {
        final durasi = _toInt(
          item['durasi_hari'] ?? _mergedData()['durasi_hari'] ?? 1,
        );

        rincianProduk.add(
          '$nama\n'
          'Harga sewa: ${_formatRupiah(harga)} / hari\n'
          'Durasi: $durasi hari\n'
          'Subtotal: ${_formatRupiah(subtotal)}',
        );
      } else {
        rincianProduk.add(
          '$nama\n'
          'Harga satuan: ${_formatRupiah(harga)}\n'
          'Jumlah: $jumlah\n'
          'Subtotal: ${_formatRupiah(subtotal)}',
        );
      }
    }

    final rincianPembayaran = paymentMethod == 'Transfer Bank (BRI)'
        ? '\nPEMBAYARAN TRANSFER BANK\n'
              'Bank: BRI\n'
              'Nomor Rekening: $nomorRekening\n'
              'Atas Nama: $namaRekening\n'
        : paymentMethod == 'QRIS Toko'
        ? '\nPEMBAYARAN QRIS\n'
              'Pembayaran QRIS hanya tersedia untuk pesanan yang diambil di toko.\n'
        : '';

    return '''
PESANAN ATHIYA CREATIVE STUDIO

Nama: ${widget.nama ?? '-'}
WhatsApp: ${widget.whatsapp ?? '-'}
Alamat: ${widget.alamat ?? '-'}
Tanggal Pengiriman: ${widget.tanggal ?? '-'}
Layanan: ${layananPesanan}

RINCIAN PRODUK
${rincianProduk.isEmpty ? '-' : rincianProduk.join('\n\n')}

RINCIAN PEMBAYARAN
Harga Produk: ${_formatRupiah(totalAmount - shippingCost)}
Ongkos Kirim: ${_formatRupiah(shippingCost)}
Total Pembayaran: ${_formatRupiah(totalAmount)}

Status Pembayaran: $paymentStatus
Metode Pembayaran: $paymentMethod
Jumlah Dibayar: ${_formatRupiah(paidAmount)}
Sisa Pembayaran: ${_formatRupiah(remainingAmount)}
$rincianPembayaran
Catatan: ${widget.catatan ?? '-'}
${isRental ? 'Tanggal Kembali: ${widget.tanggalKembali ?? '-'}' : ''}
''';
  }

  Future<void> _copyOrderMessage() async {
    await Clipboard.setData(ClipboardData(text: _getOrderMessage()));

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Rincian pesanan berhasil disalin.')),
    );
  }

  Future<void> _saveOrder() async {
    if (isSaving) return;

    if (paymentStatus == 'DP (Uang Muka)') {
      if (_dpController.text.trim().isEmpty || inputDpAmount <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Masukkan nominal DP terlebih dahulu.')),
        );
        return;
      }

      if (inputDpAmount >= totalAmount) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Nominal DP harus lebih kecil dari total pembayaran.',
            ),
          ),
        );
        return;
      }
    }

    if (paymentStatus == 'Belum Bayar') {
      paymentMethod = 'Belum Ada Pembayaran';
    }

    if (!isPickup && paymentMethod == 'QRIS Toko') {
      paymentMethod = 'Transfer Bank (BRI)';
    }

    setState(() {
      isSaving = true;
    });

    try {
      final data = _mergedData();
      final items = _getOrderItems();

      final payload = <String, dynamic>{
        ...data,
        'items': items,
        'nama': widget.nama ?? data['nama'],
        'customer_name': widget.nama ?? data['nama_pelanggan'],
        'whatsapp': widget.whatsapp ?? data['whatsapp'],
        'alamat': widget.alamat ?? data['alamat'],
        'tanggal_pengiriman': widget.tanggal ?? data['tanggal_pengiriman'],
        'layanan': layananPesanan,
        'catatan': widget.catatan ?? data['catatan'],
        'durasi_hari': widget.durasiHari ?? data['durasi_hari'] ?? 1,
        'tanggal_kembali': widget.tanggalKembali ?? data['tanggal_kembali'],
        'jarak_pengiriman_km': _toDouble(data['jarak_pengiriman_km']),
        'ongkir': shippingCost,
        'status_pembayaran': paymentStatus,
        'metode_pembayaran': paymentMethod,
        'total': totalAmount,
        'nominal_dp': paymentStatus == 'DP (Uang Muka)' ? inputDpAmount : 0,
        'jumlah_bayar': paidAmount,
        'sisa_bayar': remainingAmount,
      };

      await DatabaseHelper.instance.createOrder(payload);

      if (!mounted) return;

      setState(() {
        isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pesanan berhasil disimpan.'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan pesanan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _dpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = _getOrderItems();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Pembayaran',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: warnaUtama,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _judulBagian('Ringkasan Pesanan'),
            Card(
              color: Colors.white,
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _barisInfo('Nama Pelanggan', widget.nama ?? '-'),
                    _barisInfo('Nomor WhatsApp', widget.whatsapp ?? '-'),
                    _barisInfo('Produk', _getOrderName()),
                    _barisInfo(
                      isRental ? 'Durasi Sewa' : 'Jumlah',
                      _getQuantity(),
                    ),
                    _barisInfo(
                      'Jenis Transaksi',
                      isRental ? 'Sewa' : 'Pembelian',
                    ),
                    _barisInfo('Tanggal', widget.tanggal ?? '-'),
                    if (isRental)
                      _barisInfo(
                        'Tanggal Kembali',
                        widget.tanggalKembali ?? '-',
                      ),
                    _barisInfo('Layanan', layananPesanan),
                    if (widget.alamat != null && widget.alamat!.isNotEmpty)
                      _barisInfo('Alamat', widget.alamat!),
                    if (widget.catatan != null && widget.catatan!.isNotEmpty)
                      _barisInfo('Catatan', widget.catatan!),
                    const Divider(height: 24),
                    const Text(
                      'Rincian Harga Produk',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    if (items.isEmpty)
                      _barisInfo('Produk', _getOrderName())
                    else
                      ...items.map((item) {
                        final nama =
                            (item['nama_produk'] ?? item['name'] ?? 'Produk')
                                .toString();
                        final harga = _getItemPrice(item);
                        final jumlah = _getItemQuantity(item);
                        final subtotal = _getItemSubtotal(item);

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                nama,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isRental
                                    ? '${_formatRupiah(harga)} x ${_toInt(_mergedData()['durasi_hari'] ?? 1)} hari'
                                    : '${_formatRupiah(harga)} x $jumlah',
                                style: TextStyle(
                                  color: Colors.grey[700],
                                  fontSize: 13,
                                ),
                              ),
                              Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  _formatRupiah(subtotal),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    const Divider(height: 18),
                    _barisInfo(
                      'Harga Produk',
                      _formatRupiah(totalAmount - shippingCost),
                    ),
                    _barisInfo('Ongkos Kirim', _formatRupiah(shippingCost)),
                    const Divider(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Pembayaran',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          _formatRupiah(totalAmount),
                          style: TextStyle(
                            color: warnaUtama,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 22),
            _judulBagian('Status Pembayaran'),
            Card(
              color: Colors.white,
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: statusPembayaran.map((status) {
                  return RadioListTile<String>(
                    value: status,
                    groupValue: paymentStatus,
                    activeColor: warnaUtama,
                    title: Text(
                      status,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onChanged: (value) {
                      if (value == null) return;

                      setState(() {
                        paymentStatus = value;

                        if (value != 'DP (Uang Muka)') {
                          _dpController.clear();
                        }

                        if (value == 'Belum Bayar') {
                          paymentMethod = 'Belum Ada Pembayaran';
                        } else if (paymentMethod == 'Belum Ada Pembayaran') {
                          paymentMethod = 'Transfer Bank (BRI)';
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ),

            if (paymentStatus == 'DP (Uang Muka)') ...[
              const SizedBox(height: 16),
              _judulBagian('Nominal Uang Muka (DP)'),
              TextField(
                controller: _dpController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  hintText: 'Masukkan nominal DP',
                  prefixText: 'Rp ',
                  prefixIcon: const Icon(Icons.payments_outlined),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: warnaUtama, width: 1.5),
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              Card(
                color: Colors.pink[50],
                elevation: 0,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _barisInfo('Uang Muka', _formatRupiah(inputDpAmount)),
                      _barisInfo(
                        'Sisa Pembayaran',
                        _formatRupiah(remainingAmount),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 22),
            _judulBagian('Metode Pembayaran'),
            Card(
              color: Colors.white,
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  if (paymentStatus == 'Belum Bayar')
                    const Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        'Metode pembayaran belum dipilih karena pesanan belum dibayar.',
                      ),
                    )
                  else
                    ...metodePembayaran.map((method) {
                      return RadioListTile<String>(
                        value: method,
                        groupValue: paymentMethod,
                        activeColor: warnaUtama,
                        title: Text(
                          method,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        onChanged: (value) {
                          if (value == null) return;

                          setState(() {
                            paymentMethod = value;
                          });
                        },
                      );
                    }),
                ],
              ),
            ),

            if (paymentStatus != 'Belum Bayar' &&
                paymentMethod == 'Transfer Bank (BRI)') ...[
              const SizedBox(height: 12),
              _kotakInformasi(
                'Pembayaran dapat dilakukan melalui rekening BRI:\n'
                'Nomor Rekening: $nomorRekening\n'
                'Atas Nama: $namaRekening',
                Icons.account_balance,
              ),
            ],

            if (paymentMethod == 'QRIS Toko') ...[
              const SizedBox(height: 12),
              _kotakInformasi(
                'Pembayaran QRIS hanya berlaku untuk pesanan yang diambil langsung di toko.',
                Icons.qr_code,
              ),
            ],

            const SizedBox(height: 16),
            if (paymentStatus == 'Belum Bayar')
              _kotakInformasi(
                'Pesanan akan dicatat dengan status belum bayar. Pembayaran dapat dilakukan kemudian.',
                Icons.info_outline,
              )
            else if (paymentStatus == 'DP (Uang Muka)')
              _kotakInformasi(
                'Pesanan akan dicatat sebagai pembayaran DP. Sisa pembayaran perlu dilunasi kemudian.',
                Icons.pending_actions,
              )
            else
              _kotakInformasi(
                'Pembayaran dinyatakan lunas. Pastikan nominal dan metode pembayaran sudah sesuai.',
                Icons.check_circle_outline,
              ),

            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: _copyOrderMessage,
                icon: const Icon(Icons.copy),
                label: const Text('Salin Rincian Pesanan'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: warnaUtama,
                  side: BorderSide(color: warnaUtama),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: isSaving ? null : _saveOrder,
                style: ElevatedButton.styleFrom(
                  backgroundColor: warnaUtama,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: isSaving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Simpan Pesanan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _judulBagian(String judul) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        judul,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _barisInfo(String judul, String nilai) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              judul,
              style: TextStyle(color: Colors.grey[700], fontSize: 13),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: Text(
              nilai,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kotakInformasi(String pesan, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.pink[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: warnaUtama),
          const SizedBox(width: 10),
          Expanded(child: Text(pesan, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}
