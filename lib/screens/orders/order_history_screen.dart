import 'package:flutter/material.dart';

import '../../database/database_helper.dart';

class OrderHistoryScreen extends StatefulWidget {
  final String initialFilter;

  const OrderHistoryScreen({super.key, this.initialFilter = 'Semua'});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  List<Map<String, dynamic>> orders = [];
  bool isLoading = true;
  String selectedFilter = 'Semua';

  final List<String> filters = [
    'Semua',
    'Sedang Disewa',
    'Menunggu',
    'Diproses',
    'Selesai',
    'Dibatalkan',
  ];

  @override
  void initState() {
    super.initState();

    selectedFilter = filters.contains(widget.initialFilter)
        ? widget.initialFilter
        : 'Semua';

    loadOrders();
  }

  // MEMBACA ANGKA DARI DATABASE
  int _toInt(dynamic value) {
    if (value == null) return 0;

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(value.toString()) ?? 0;
  }

  // MENYERAGAMKAN PENULISAN STATUS
  String _normalizeStatus(dynamic value) {
    final status = (value ?? '').toString().trim().toLowerCase();

    switch (status) {
      case 'menunggu':
        return 'Menunggu';
      case 'diproses':
        return 'Diproses';
      case 'selesai':
        return 'Selesai';
      case 'dibatalkan':
        return 'Dibatalkan';
      case 'dikirim':
        return 'Dikirim';
      default:
        return status.isEmpty ? 'Menunggu' : status;
    }
  }

  // MEMBACA STATUS PESANAN
  String _getStatus(Map<String, dynamic> order) {
    return _normalizeStatus(order['status_pesanan'] ?? order['status']);
  }

  // MEMBACA JENIS PRODUK
  String _getJenisProduk(Map<String, dynamic> order) {
    return (order['jenis_transaksi'] ?? order['jenis_produk'] ?? '')
        .toString()
        .toLowerCase();
  }

  // MEMBEDAKAN PESANAN SEWA DAN BUKET
  bool _isRental(Map<String, dynamic> order) {
    return _getJenisProduk(order).contains('sewa');
  }

  // MEMERIKSA PAPAN YANG MASIH DISEWA
  bool _isRentalActive(Map<String, dynamic> order) {
    final status = _getStatus(order).toLowerCase();

    return _isRental(order) && status != 'selesai' && status != 'dibatalkan';
  }

  // MEMILIH STATUS SESUAI JENIS PESANAN
  List<String> _statusOptions(Map<String, dynamic> order) {
    if (_isRental(order)) {
      return ['Menunggu', 'Diproses', 'Selesai', 'Dibatalkan'];
    }

    return ['Diproses', 'Selesai', 'Dibatalkan'];
  }

  // MEMUAT DATA PESANAN
  Future<void> loadOrders() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
    });

    try {
      final data = await DatabaseHelper.instance.getSellerOrders();

      if (!mounted) return;

      setState(() {
        orders = data;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat riwayat pesanan: $e')),
      );
    }
  }

  // FORMAT RUPIAH
  String formatRupiah(int angka) {
    final text = angka.toString();
    final result = StringBuffer();

    for (int i = 0; i < text.length; i++) {
      result.write(text[i]);

      final sisa = text.length - i - 1;

      if (sisa > 0 && sisa % 3 == 0) {
        result.write('.');
      }
    }

    return 'Rp${result.toString()}';
  }

  // MENYARING PESANAN BERDASARKAN TAB
  List<Map<String, dynamic>> get filteredOrders {
    if (selectedFilter == 'Semua') {
      return orders;
    }

    if (selectedFilter == 'Sedang Disewa') {
      return orders.where((order) {
        return _isRentalActive(order);
      }).toList();
    }

    return orders.where((order) {
      final status = _getStatus(order);

      return status.toLowerCase() == selectedFilter.toLowerCase();
    }).toList();
  }

  // MENGUBAH STATUS PESANAN
  Future<void> updateStatus(int transactionId, String newStatus) async {
    try {
      await DatabaseHelper.instance.updateOrderStatus(transactionId, newStatus);

      await loadOrders();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status pesanan berhasil diubah menjadi $newStatus'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengubah status pesanan: $e')),
      );
    }
  }

  // KONFIRMASI PELUNASAN
  Future<void> confirmPelunasan(Map<String, dynamic> order) async {
    final transactionId = _toInt(order['transaction_id']);
    final sisaBayar = _toInt(order['sisa_bayar']);

    final nama =
        (order['customer_name'] ?? order['nama_pelanggan'] ?? 'Pelanggan')
            .toString();

    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Catat Pelunasan'),
          content: Text(
            'Apakah pembayaran dari $nama sebesar '
            '${formatRupiah(sisaBayar)} sudah diterima?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.pinkAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text('Ya, Lunas'),
            ),
          ],
        );
      },
    );

    if (konfirmasi != true) return;

    try {
      await DatabaseHelper.instance.lunasiPembayaran(transactionId);

      await loadOrders();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pembayaran berhasil dicatat sebagai Lunas'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mencatat pelunasan: $e')));
    }
  }

  // WARNA STATUS PESANAN
  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'selesai':
        return Colors.green;
      case 'dibatalkan':
        return Colors.red;
      case 'diproses':
        return Colors.orange;
      case 'menunggu':
        return Colors.grey;
      case 'dikirim':
        return Colors.blue;
      default:
        return Colors.pinkAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayedOrders = filteredOrders;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Pesanan'),
        backgroundColor: const Color(0xFF5B7C99),
        foregroundColor: Colors.white,
      ),

      body: Column(
        children: [
          // TAB FILTER PESANAN
          SizedBox(
            height: 58,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              itemCount: filters.length,
              itemBuilder: (context, index) {
                final filter = filters[index];
                final selected = selectedFilter == filter;

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filter),
                    selected: selected,
                    selectedColor: const Color(0xFFD98A9C),
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : Colors.black87,
                    ),
                    onSelected: (_) {
                      setState(() {
                        selectedFilter = filter;
                      });
                    },
                  ),
                );
              },
            ),
          ),

          // DAFTAR PESANAN
          Expanded(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF5B7C99)),
                  )
                : displayedOrders.isEmpty
                ? const Center(child: Text('Belum ada riwayat pesanan'))
                : RefreshIndicator(
                    onRefresh: loadOrders,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: displayedOrders.length,
                      itemBuilder: (context, index) {
                        final order = displayedOrders[index];

                        final transactionId = _toInt(order['transaction_id']);

                        final total = _toInt(order['total']);

                        final sisaBayar = _toInt(order['sisa_bayar']);

                        final status = _getStatus(order);

                        final statusPembayaran =
                            (order['status_pembayaran'] ?? 'Belum Bayar')
                                .toString();

                        final statusBayarNormal = statusPembayaran
                            .trim()
                            .toLowerCase();

                        final perluPelunasan =
                            sisaBayar > 0 &&
                            (statusBayarNormal.contains('dp') ||
                                statusBayarNormal.contains('belum bayar')) &&
                            status.toLowerCase() != 'dibatalkan';

                        final nama =
                            (order['customer_name'] ??
                                    order['nama_pelanggan'] ??
                                    '-')
                                .toString();

                        final whatsapp = (order['whatsapp'] ?? '-').toString();

                        final alamat = (order['alamat'] ?? '-').toString();

                        final produk = (order['nama_produk'] ?? '-').toString();

                        final tanggal = (order['tanggal_pengiriman'] ?? '-')
                            .toString();

                        final layanan = (order['layanan'] ?? '-').toString();

                        final catatan = (order['catatan'] ?? '-').toString();

                        final isRental = _isRental(order);

                        final sedangDisewa = _isRentalActive(order);

                        final statusOptions = _statusOptions(order);

                        final statusDropdown = statusOptions.contains(status)
                            ? status
                            : statusOptions.first;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 14),
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // JUDUL DAN STATUS
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Detail Pesanan',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),

                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: getStatusColor(status)
                                            .withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        status,
                                        style: TextStyle(
                                          color: getStatusColor(status),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const Divider(height: 22),

                                // DETAIL PESANAN
                                _infoRow(
                                  'Jenis Pesanan',
                                  isRental ? 'Sewa' : 'Buket',
                                ),

                                if (isRental)
                                  _infoRow(
                                    'Status Papan',
                                    sedangDisewa
                                        ? 'Sedang Disewa'
                                        : 'Sudah Dikembalikan',
                                  ),

                                _infoRow('Nama Pelanggan', nama),

                                _infoRow('WhatsApp', whatsapp),

                                _infoRow('Alamat', alamat),

                                _infoRow('Produk', produk),

                                _infoRow('Tanggal Pengiriman', tanggal),

                                _infoRow('Layanan', layanan),

                                _infoRow('Catatan', catatan),

                                const Divider(height: 22),

                                // PEMBAYARAN
                                _infoRow(
                                  'Total Pembayaran',
                                  formatRupiah(total),
                                ),

                                _infoRow('Status Pembayaran', statusPembayaran),

                                if (sisaBayar > 0)
                                  _infoRow(
                                    'Sisa Pembayaran',
                                    formatRupiah(sisaBayar),
                                  ),

                                // TOMBOL PELUNASAN
                                if (perluPelunasan) ...[
                                  const SizedBox(height: 12),

                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 12,
                                        ),
                                      ),
                                      onPressed: () {
                                        confirmPelunasan(order);
                                      },
                                      icon: const Icon(Icons.payments),
                                      label: const Text('Catat Pelunasan'),
                                    ),
                                  ),
                                ],

                                const SizedBox(height: 12),

                                // UBAH STATUS
                                const Text(
                                  'Ubah Status Pesanan',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),

                                const SizedBox(height: 6),

                                DropdownButtonFormField<String>(
                                  value: statusDropdown,
                                  decoration: InputDecoration(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  items: statusOptions.map((value) {
                                    return DropdownMenuItem<String>(
                                      value: value,
                                      child: Text(value),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    if (value != null && value != status) {
                                      updateStatus(transactionId, value);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // BARIS INFORMASI PESANAN
  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 145,
            child: Text(
              label,
              style: const TextStyle(color: Colors.black54, fontSize: 13),
            ),
          ),

          const Text(': '),

          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
