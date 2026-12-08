import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../database/database_helper.dart';

class ProductManagementScreen extends StatefulWidget {
  const ProductManagementScreen({super.key});

  @override
  State<ProductManagementScreen> createState() =>
      _ProductManagementScreenState();
}

class _ProductManagementScreenState extends State<ProductManagementScreen> {
  List<Map<String, dynamic>> products = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final data = await DatabaseHelper.instance.getAllProducts();
      if (mounted) {
        setState(() {
          products = data;
          loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          products = [];
          loading = false;
        });
      }
    }
  }

  bool _isRentalProduct(Map<String, dynamic> product) {
    final combined =
        '${product['category'] ?? ''} ${product['type'] ?? ''} ${product['name'] ?? ''}'
            .toLowerCase();
    return combined.contains('sewa') || combined.contains('akrilik');
  }

  Future<void> _changeStock(Map<String, dynamic> product) async {
    final controller = TextEditingController(text: '1');
    final isRental = _isRentalProduct(product);

    final amount = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Stok ${product['name']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isRental
                  ? 'Sewa: stok berkurang saat disewa & kembali otomatis saat Selesai.'
                  : 'Terjual: stok berkurang otomatis saat pesanan dibuat.',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Jumlah tambah (+) atau kurangi (-)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              int.tryParse(controller.text) ?? 0,
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (amount == null || amount == 0) return;

    await DatabaseHelper.instance.changeStock(
      productId: product['id'],
      change: amount,
      kind: amount > 0 ? 'Masuk' : 'Keluar',
      note: 'Perubahan stok oleh penjual',
    );
    await _load();
  }

  Widget _buildProductImage(Map<String, dynamic> product) {
    final dynamic rawImageData = product['image_data'];
    final imagePath = product['image']?.toString() ?? '';

    if (rawImageData is List<int> && rawImageData.isNotEmpty) {
      return Image.memory(
        Uint8List.fromList(rawImageData),
        width: 55,
        height: 55,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.local_florist),
      );
    }

    if (imagePath.isNotEmpty) {
      return Image.asset(
        imagePath,
        width: 55,
        height: 55,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.local_florist),
      );
    }

    return const Icon(Icons.local_florist);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manajemen Produk'),
        backgroundColor: const Color(0xFF5B7C99),
        foregroundColor: Colors.white,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final product = products[index];
                  final isRental = _isRentalProduct(product);
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: _buildProductImage(product),
                      ),
                      title: Text(
                        product['name'],
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        'Stok: ${product['stock']} • ${product['category']}${isRental ? ' (Sewa)' : ''}',
                      ),
                      trailing: IconButton(
                        onPressed: () => _changeStock(product),
                        icon: const Icon(
                          Icons.inventory_2_outlined,
                          color: Color(0xFFD98A9C),
                        ),
                        tooltip: 'Ubah stok',
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
