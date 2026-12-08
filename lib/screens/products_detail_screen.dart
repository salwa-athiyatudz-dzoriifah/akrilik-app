import 'package:flutter/material.dart';

import 'orders/order_screen.dart';

class DetailProdukScreen extends StatelessWidget {
  final Map<String, dynamic> product;

  const DetailProdukScreen({super.key, required this.product});

  String formatRupiah(int harga) {
    return 'Rp ${harga.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]}.')}';
  }

  bool get _isSewa {
    final typeVal = (product['type'] ?? '').toString().toLowerCase();
    final catVal = (product['category'] ?? '').toString().toLowerCase();
    return typeVal.contains('sewa') || catVal.contains('akrilik');
  }

  @override
  Widget build(BuildContext context) {
    final String namaProduk = (product['name'] as String?) ?? 'Produk';
    final String kategoriProduk = (product['category'] as String?) ?? 'Umum';
    final int harga = (product['price'] as num?)?.toInt() ?? 0;
    final String imageProduk =
        (product['image'] as String?) ??
        'assets/images/default/default_product.jpg';
    final String deskripsiProduk =
        (product['description'] as String?) ??
        'Deskripsi produk belum tersedia.';
    final bool isSewa = _isSewa;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Produk'),
        backgroundColor: const Color(0xFF5B7C99),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // FOTO PRODUK
            Container(
              width: double.infinity,
              height: 240,
              decoration: BoxDecoration(
                color: const Color(0xFFF8EAF0),
                borderRadius: BorderRadius.circular(20),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.asset(
                  imageProduk,
                  width: double.infinity,
                  height: 240,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Center(
                    child: Icon(
                      isSewa ? Icons.filter_frames : Icons.local_florist,
                      size: 80,
                      color: Colors.pinkAccent,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // BADGE SISTEM TRANSAKSI & KATEGORI
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isSewa
                        ? Colors.purple.shade50
                        : Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isSewa ? 'Sistem Sewa (Min. 1 Hari)' : 'Sistem Jual',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isSewa ? Colors.purple : Colors.orange.shade800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  kategoriProduk,
                  style: TextStyle(fontSize: 15, color: Colors.grey.shade700),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // NAMA PRODUK
            Text(
              namaProduk,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            // HARGA
            Text(
              isSewa ? '${formatRupiah(harga)} / hari' : formatRupiah(harga),
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Color(0xFFD98A9C),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Deskripsi & Catatan Item',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Text(
              deskripsiProduk,
              style: const TextStyle(fontSize: 16, height: 1.5),
            ),

            const SizedBox(height: 30),

            // TOMBOL CATAT PESANAN
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => OrderScreen(product: product),
                    ),
                  );
                },
                icon: const Icon(Icons.add_shopping_cart),
                label: Text(
                  isSewa ? 'Catat Sewa Akrilik' : 'Catat Pesanan Buket',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD98A9C),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
