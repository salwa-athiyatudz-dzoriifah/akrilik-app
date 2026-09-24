import 'package:flutter/material.dart';

import 'detail_produk_screen.dart';
import '../data/products.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String kategori = 'Semua';

  String formatRupiah(int harga) {
    return 'Rp ${harga.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]}.')}';
  }

  @override
  Widget build(BuildContext context) {
    final filteredProducts = kategori == 'Semua'
        ? products
        : products.where((p) => p['category'] == kategori).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Athiya Creative Studio',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),

        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
      ),

      body: Column(
        children: [
          const SizedBox(height: 15),

          // KATEGORI
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,

            padding: const EdgeInsets.symmetric(horizontal: 16),

            child: Row(
              children: [
                kategoriButton('Semua'),
                kategoriButton('Buket'),
                kategoriButton('Papan Akrilik'),
              ],
            ),
          ),

          const SizedBox(height: 15),

          // PRODUK
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),

              itemCount: filteredProducts.length,

              itemBuilder: (context, index) {
                final product = filteredProducts[index];

                return Card(
                  margin: const EdgeInsets.only(bottom: 15),

                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),

                    leading: Container(
                      width: 65,
                      height: 65,

                      decoration: BoxDecoration(
                        color: Colors.pink.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),

                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          product['image'],
                          width: 65,
                          height: 65,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),

                    title: Text(
                      product['name'],
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),

                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 8),

                      child: Text(
                        formatRupiah(product['price']),
                        style: const TextStyle(
                          color: Colors.pinkAccent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    trailing: const Icon(Icons.arrow_forward_ios, size: 18),

                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              DetailProdukScreen(product: product),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget kategoriButton(String nama) {
    final aktif = kategori == nama;

    return Padding(
      padding: const EdgeInsets.only(right: 8),

      child: ChoiceChip(
        label: Text(nama),

        selected: aktif,

        selectedColor: Colors.pinkAccent,

        labelStyle: TextStyle(color: aktif ? Colors.white : Colors.black),

        onSelected: (_) {
          setState(() {
            kategori = nama;
          });
        },
      ),
    );
  }
}
