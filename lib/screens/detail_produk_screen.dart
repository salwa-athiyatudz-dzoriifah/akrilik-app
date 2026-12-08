import 'package:flutter/material.dart';

import 'order_screen.dart';

class DetailProdukScreen extends StatelessWidget {
  final Map<String, dynamic> product;

  const DetailProdukScreen({super.key, required this.product});

  String formatRupiah(int harga) {
    return 'Rp ${harga.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]}.')}';
  }

  @override
  Widget build(BuildContext context) {
    final String namaProduk = (product['name'] as String?) ?? 'Produk';
    final String kategoriProduk = (product['category'] as String?) ?? 'Umum';
    final int harga = (product['price'] as int?) ?? 0;
    final String imageProduk =
        (product['image'] as String?) ??
        'assets/images/default/default_product.jpg';
    final String deskripsiProduk =
        (product['description'] as String?) ??
        'Deskripsi produk belum tersedia.';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Produk'),

        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            // GAMBAR / ICON
            Container(
              width: double.infinity,
              height: 240,

              decoration: BoxDecoration(
                color: Colors.pink.shade50,

                borderRadius: BorderRadius.circular(20),
              ),

              child: Image.asset(
                imageProduk,
                width: 100,
                height: 100,
                fit: BoxFit.contain,
                color: Colors.pinkAccent,
                colorBlendMode: BlendMode.modulate,
              ),
            ),

            const SizedBox(height: 20),

            // NAMA
            Text(
              namaProduk,

              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            // KATEGORI
            Text(
              kategoriProduk,

              style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
            ),

            const SizedBox(height: 15),

            // HARGA
            Text(
              formatRupiah(harga),

              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.pinkAccent,
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Deskripsi',

              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Text(
              deskripsiProduk,

              style: const TextStyle(fontSize: 16, height: 1.5),
            ),

            const SizedBox(height: 30),

            // PESAN
            SizedBox(
              width: double.infinity,

              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,

                    MaterialPageRoute(
                      builder: (context) => OrderScreen(product: product),
                    ),
                  );
                },

                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pinkAccent,

                  foregroundColor: Colors.white,

                  padding: const EdgeInsets.symmetric(vertical: 16),

                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),

                child: const Text(
                  'Pesan Sekarang',

                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
