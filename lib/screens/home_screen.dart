import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../database/database_helper.dart';
import 'products_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Map<String, dynamic>> products = [];
  bool loading = true;

  String kategori = 'Semua';

  final List<String> kategoriProduk = [
    'Semua',
    'Buket',
    'Papan Akrilik',
    'Frame LED',
  ];

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  // MEMUAT PRODUK DARI DATABASE
  Future<void> _loadProducts() async {
    try {
      final data = await DatabaseHelper.instance.getAllProducts();

      if (!mounted) return;

      setState(() {
        products = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memuat produk: $e')));
    }
  }

  // FILTER PRODUK BERDASARKAN KATEGORI
  List<Map<String, dynamic>> get filteredProducts {
    if (kategori == 'Semua') {
      return products;
    }

    return products.where((product) {
      return (product['category'] ?? '').toString().toLowerCase().trim() ==
          kategori.toLowerCase().trim();
    }).toList();
  }

  // FORMAT RUPIAH
  String formatRupiah(int harga) {
    return 'Rp ${harga.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]}.')}';
  }

  // MENENTUKAN JENIS SEWA
  bool _isProdukSewa(Map<String, dynamic> product) {
    final typeVal = (product['type'] ?? '').toString().toLowerCase();
    final catVal = (product['category'] ?? '').toString().toLowerCase();

    return typeVal.contains('sewa') || catVal.contains('akrilik');
  }

  // MENAMPILKAN FOTO PRODUK
  Widget _productImage(Map<String, dynamic> product) {
    final dynamic imageData = product['image_data'];
    final String imagePath = (product['image'] ?? '').toString();

    if (imageData is List<int> && imageData.isNotEmpty) {
      return Image.memory(
        Uint8List.fromList(imageData),
        width: 65,
        height: 65,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _defaultImage(product);
        },
      );
    }

    if (imagePath.isNotEmpty) {
      return Image.asset(
        imagePath,
        width: 65,
        height: 65,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _defaultImage(product);
        },
      );
    }

    return _defaultImage(product);
  }

  Widget _defaultImage(Map<String, dynamic> product) {
    final isSewa = _isProdukSewa(product);

    return Container(
      width: 65,
      height: 65,
      color: const Color(0xFFF8EAF0),
      child: Icon(
        isSewa ? Icons.filter_frames : Icons.local_florist,
        color: const Color(0xFFD98A9C),
        size: 32,
      ),
    );
  }

  // MEMBUKA FORM TAMBAH PRODUK
  Future<void> _showAddProductDialog() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return _AddProductDialog(
          kategoriProduk: kategoriProduk
              .where((item) => item != 'Semua')
              .toList(),
        );
      },
    );

    if (result == true) {
      await _loadProducts();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Produk baru berhasil ditambahkan'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tampilProduk = filteredProducts;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Katalog Produk',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF5B7C99),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _showAddProductDialog,
            tooltip: 'Tambah Produk',
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                const SizedBox(height: 15),

                // FILTER KATEGORI
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: kategoriProduk.map((item) {
                      return kategoriButton(item);
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 12),

                // DAFTAR PRODUK
                Expanded(
                  child: tampilProduk.isEmpty
                      ? const Center(
                          child: Text(
                            'Belum ada produk pada kategori ini.',
                            style: TextStyle(color: Colors.black54),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadProducts,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: tampilProduk.length,
                            itemBuilder: (context, index) {
                              final product = tampilProduk[index];

                              final isSewa = _isProdukSewa(product);

                              final harga =
                                  (product['price'] as num?)?.toInt() ?? 0;

                              return Card(
                                margin: const EdgeInsets.only(bottom: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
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
                                      child: _productImage(product),
                                    ),
                                  ),
                                  title: Text(
                                    product['name']?.toString() ?? 'Produk',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Wrap(
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 8,
                                      runSpacing: 5,
                                      children: [
                                        Text(
                                          isSewa
                                              ? '${formatRupiah(harga)} / hari'
                                              : formatRupiah(harga),
                                          style: const TextStyle(
                                            color: Color(0xFFD98A9C),
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSewa
                                                ? Colors.purple.shade50
                                                : Colors.orange.shade50,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Text(
                                            isSewa ? 'Sewa' : 'Jual',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: isSewa
                                                  ? Colors.purple
                                                  : Colors.orange.shade800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  trailing: const Icon(
                                    Icons.arrow_forward_ios,
                                    size: 18,
                                  ),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            DetailProdukScreen(
                                              product: product,
                                            ),
                                      ),
                                    );
                                  },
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

  // TOMBOL KATEGORI
  Widget kategoriButton(String nama) {
    final aktif = kategori == nama;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(nama),
        selected: aktif,
        selectedColor: const Color(0xFFD98A9C),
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

// ======================================================
// FORM TAMBAH PRODUK
// Controller dimiliki oleh StatefulWidget ini.
// Controller akan di-dispose saat dialog benar-benar
// selesai ditutup.
// ======================================================

class _AddProductDialog extends StatefulWidget {
  final List<String> kategoriProduk;

  const _AddProductDialog({required this.kategoriProduk});

  @override
  State<_AddProductDialog> createState() => _AddProductDialogState();
}

class _AddProductDialogState extends State<_AddProductDialog> {
  final formKey = GlobalKey<FormState>();

  final namaController = TextEditingController();
  final hargaController = TextEditingController();
  final stokController = TextEditingController(text: '1');
  final deskripsiController = TextEditingController();

  String kategoriBaru = 'Buket';
  String jenisProduk = 'Jual';

  Uint8List? imageData;

  bool saving = false;

  final imagePicker = ImagePicker();

  @override
  void dispose() {
    namaController.dispose();
    hargaController.dispose();
    stokController.dispose();
    deskripsiController.dispose();

    super.dispose();
  }

  // MEMILIH FOTO DARI GALERI
  Future<void> pilihFoto() async {
    if (saving) return;

    try {
      final XFile? image = await imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1200,
      );

      if (image == null || !mounted) return;

      final bytes = await image.readAsBytes();

      if (!mounted) return;

      setState(() {
        imageData = bytes;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memilih foto: $e')));
    }
  }

  // MENYIMPAN PRODUK KE DATABASE
  Future<void> simpanProduk() async {
    if (saving) return;

    if (!formKey.currentState!.validate()) return;

    setState(() {
      saving = true;
    });

    try {
      await DatabaseHelper.instance.addProduct(
        name: namaController.text.trim(),
        category: kategoriBaru,
        price: int.parse(hargaController.text.trim()),
        type: jenisProduk,
        description: deskripsiController.text.trim(),
        stock: jenisProduk == 'Sewa'
            ? 1
            : int.parse(stokController.text.trim()),
        imageData: imageData,
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        saving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan produk: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Tambah Produk',
        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.pinkAccent),
      ),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // FOTO PRODUK
                Center(
                  child: Column(
                    children: [
                      Container(
                        width: 130,
                        height: 130,
                        decoration: BoxDecoration(
                          color: Colors.pink.shade50,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: imageData != null
                              ? Image.memory(imageData!, fit: BoxFit.cover)
                              : const Icon(
                                  Icons.add_a_photo,
                                  size: 45,
                                  color: Colors.pinkAccent,
                                ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: saving ? null : pilihFoto,
                        icon: const Icon(Icons.image),
                        label: const Text('Pilih Foto'),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 15),

                // NAMA PRODUK
                TextFormField(
                  controller: namaController,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Nama Produk',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.shopping_bag),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nama produk harus diisi';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 12),

                // KATEGORI
                DropdownButtonFormField<String>(
                  initialValue: kategoriBaru,
                  decoration: const InputDecoration(
                    labelText: 'Kategori Produk',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.category),
                  ),
                  items: widget.kategoriProduk.map((item) {
                    return DropdownMenuItem(value: item, child: Text(item));
                  }).toList(),
                  onChanged: saving
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() {
                              kategoriBaru = value;
                            });
                          }
                        },
                ),

                const SizedBox(height: 12),

                // JENIS PRODUK
                DropdownButtonFormField<String>(
                  initialValue: jenisProduk,
                  decoration: const InputDecoration(
                    labelText: 'Jenis Produk',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.sell),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Jual', child: Text('Jual')),
                    DropdownMenuItem(value: 'Sewa', child: Text('Sewa')),
                  ],
                  onChanged: saving
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() {
                              jenisProduk = value;
                            });
                          }
                        },
                ),

                const SizedBox(height: 12),

                // HARGA
                TextFormField(
                  controller: hargaController,
                  enabled: !saving,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Harga (Rp)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.payments),
                  ),
                  validator: (value) {
                    final harga = int.tryParse(value ?? '');

                    if (harga == null || harga <= 0) {
                      return 'Masukkan harga yang valid';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 12),

                // STOK
                TextFormField(
                  controller: stokController,
                  keyboardType: TextInputType.number,
                  enabled: jenisProduk == 'Jual' && !saving,
                  decoration: InputDecoration(
                    labelText: 'Stok Awal',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.inventory),
                    helperText: jenisProduk == 'Sewa'
                        ? 'Stok produk sewa otomatis 1 unit'
                        : 'Masukkan jumlah stok produk',
                  ),
                  validator: (value) {
                    if (jenisProduk == 'Sewa') return null;

                    final stok = int.tryParse(value ?? '');

                    if (stok == null || stok < 0) {
                      return 'Masukkan stok yang valid';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 12),

                // DESKRIPSI
                TextFormField(
                  controller: deskripsiController,
                  enabled: !saving,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi Produk',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.description),
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        ElevatedButton.icon(
          onPressed: saving ? null : simpanProduk,
          icon: saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.save),
          label: Text(saving ? 'Menyimpan...' : 'Simpan Produk'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.pinkAccent,
            foregroundColor: Colors.white,
          ),
        ),
      ],
    );
  }
}
