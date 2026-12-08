import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import 'orders/order_history_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? summary;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String formatRupiah(int value) {
    return 'Rp ${value.toString().replaceAllMapped(RegExp(r'\d(?=(\d{3})+(?!\d))'), (m) => '${m[0]}.')}';
  }

  int getValue(String key) {
    return (summary?[key] as num?)?.toInt() ?? 0;
  }

  Future<void> _load() async {
    try {
      final data = await DatabaseHelper.instance.getDashboardSummary();

      if (!mounted) return;

      setState(() {
        summary = data;
        errorMessage = null;
      });
    } catch (e) {
      debugPrint('ERROR DASHBOARD: $e');

      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        summary = null;
      });
    }
  }

  Future<void> _openOrdersWithFilter(String filter) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OrderHistoryScreen(initialFilter: filter),
      ),
    );

    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Penjual'),
        backgroundColor: const Color(0xFF5B7C99),
        foregroundColor: Colors.white,
      ),
      body: summary == null
          ? Center(
              child: errorMessage == null
                  ? const CircularProgressIndicator()
                  : Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Colors.red,
                            size: 40,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Gagal memuat data dashboard',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Text(errorMessage!, textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _load,
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _card(
                        title: 'Total Pesanan',
                        value: '${getValue('total_orders')}',
                        hint: 'Lihat semua',
                        onTap: () => _openOrdersWithFilter('Semua'),
                      ),
                      _card(
                        title: 'Pesanan Menunggu',
                        value: '${getValue('waiting')}',
                        hint: 'Lihat daftar',
                        onTap: () => _openOrdersWithFilter('Menunggu'),
                      ),
                      _card(
                        title: 'Pesanan Diproses',
                        value: '${getValue('processing')}',
                        hint: 'Lihat daftar',
                        onTap: () => _openOrdersWithFilter('Diproses'),
                      ),
                      _card(
                        title: 'Pesanan Dikirim',
                        value: '${getValue('shipped')}',
                        hint: 'Lihat daftar',
                        onTap: () => _openOrdersWithFilter('Dikirim'),
                      ),
                      _card(
                        title: 'Pesanan Selesai',
                        value: '${getValue('completed')}',
                        hint: 'Lihat daftar',
                        onTap: () => _openOrdersWithFilter('Selesai'),
                      ),
                      _card(
                        title: 'Pesanan Dibatalkan',
                        value: '${getValue('cancelled')}',
                        hint: 'Lihat daftar',
                        onTap: () => _openOrdersWithFilter('Dibatalkan'),
                      ),
                      _card(
                        title: 'Sedang Disewa',
                        value: '${getValue('active_rentals')} Papan',
                        hint: 'Cek papan keluar',
                        onTap: () => _openOrdersWithFilter('Sedang Disewa'),
                      ),
                      _card(
                        title: 'Total Pelanggan',
                        value: '${getValue('total_customers')}',
                      ),
                      _card(
                        title: 'Total Penjualan',
                        value: formatRupiah(getValue('total_sales')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget _card({
    required String title,
    required String value,
    String? hint,
    VoidCallback? onTap,
  }) {
    return SizedBox(
      width: 170,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Card(
          color: const Color(0xFFD98A9C),
          elevation: 1,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (onTap != null)
                      const Icon(
                        Icons.arrow_forward_ios,
                        size: 14,
                        color: Color(0xFF27303F),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF27303F),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF27303F),
                  ),
                ),
                if (hint != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    hint,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF27303F),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
