import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'payment_screen.dart';

class OrderScreen extends StatefulWidget {
  final dynamic product;

  const OrderScreen({super.key, required this.product});

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _whatsappController = TextEditingController();
  final TextEditingController _alamatController = TextEditingController();
  final TextEditingController _catatanController = TextEditingController();
  final TextEditingController _jarakController = TextEditingController();
  final TextEditingController _tanggalPengirimanController =
      TextEditingController();
  final TextEditingController _tanggalKembaliController =
      TextEditingController();

  final Color warnaUtama = const Color(0xFF5B7C99);

  int _jumlah = 1;
  int _lamaSewa = 1;
  double _jarakKm = 0;

  DateTime? _tanggalPengiriman;
  DateTime? _tanggalKembali;

  String _layananPengiriman = 'Ambil di Toko (Self Pick-up)';

  // Mengambil ID produk.
  String _productId() {
    final product = widget.product;

    if (product is Map) {
      return (product['id'] ?? product['product_id'] ?? '').toString();
    }

    try {
      return product.id.toString();
    } catch (_) {
      return '';
    }
  }

  // Mengambil nama produk.
  String _productName() {
    final product = widget.product;

    if (product is Map) {
      return (product['name'] ?? product['nama'] ?? 'Produk').toString();
    }

    try {
      return product.name.toString();
    } catch (_) {
      return 'Produk';
    }
  }

  // Mengambil kategori produk.
  String _productCategory() {
    final product = widget.product;

    if (product is Map) {
      return (product['category'] ??
              product['kategori'] ??
              product['type'] ??
              '')
          .toString();
    }

    try {
      return product.category.toString();
    } catch (_) {
      return '';
    }
  }

  // Mengambil gambar produk.
  String _productImage() {
    final product = widget.product;

    if (product is Map) {
      return (product['image'] ?? product['gambar'] ?? '').toString();
    }

    try {
      return product.image.toString();
    } catch (_) {
      return '';
    }
  }

  // Mengambil harga produk.
  int _unitPrice() {
    final product = widget.product;
    dynamic harga;

    if (product is Map) {
      harga = product['price'] ?? product['harga'] ?? 0;
    } else {
      try {
        harga = product.price;
      } catch (_) {
        harga = 0;
      }
    }

    if (harga is num) return harga.toInt();

    return int.tryParse(harga.toString()) ?? 0;
  }

  // Menentukan apakah produk merupakan barang sewa.
  bool _isSewaProduct() {
    final informasi = '${_productCategory()} ${_productName()}'.toLowerCase();

    return informasi.contains('sewa') || informasi.contains('akrilik');
  }

  bool _needsAddress() {
    return _layananPengiriman != 'Ambil di Toko (Self Pick-up)';
  }

  // Menghitung ongkos kirim.
  int _hitungOngkir() {
    if (_layananPengiriman == 'Ambil di Toko (Self Pick-up)') {
      return 0;
    }

    if (_layananPengiriman == 'Dikirim Ekspedisi') {
      return 20000;
    }

    if (_jarakKm <= 7) {
      return 0;
    }

    return (((_jarakKm - 7) / 7).ceil()) * 5000;
  }

  // Menghitung subtotal produk.
  int _productSubtotal() {
    if (_isSewaProduct()) {
      return _unitPrice() * _jumlah * _lamaSewa;
    }

    return _unitPrice() * _jumlah;
  }

  // Menghitung total pembayaran.
  int _totalAmount() {
    return _productSubtotal() + _hitungOngkir();
  }

  // Format rupiah.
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

  // Memilih tanggal pengiriman.
  Future<void> _pilihTanggalPengiriman() async {
    final tanggal = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context)
              .copyWith(colorScheme: ColorScheme.light(primary: warnaUtama)),
          child: child!,
        );
      },
    );

    if (tanggal != null) {
      setState(() {
        _tanggalPengiriman = tanggal;
        _tanggalPengirimanController.text =
            '${tanggal.day}/${tanggal.month}/${tanggal.year}';

        if (_isSewaProduct()) {
          _tanggalKembali = tanggal.add(Duration(days: _lamaSewa));

          _tanggalKembaliController.text =
              '${_tanggalKembali!.day}/${_tanggalKembali!.month}/${_tanggalKembali!.year}';
        }
      });
    }
  }

  // Memperbarui tanggal kembali saat lama sewa berubah.
  void _perbaruiTanggalKembali() {
    if (_tanggalPengiriman != null) {
      setState(() {
        _tanggalKembali = _tanggalPengiriman!.add(Duration(days: _lamaSewa));

        _tanggalKembaliController.text =
            '${_tanggalKembali!.day}/${_tanggalKembali!.month}/${_tanggalKembali!.year}';
      });
    }
  }

  // Melanjutkan ke halaman pembayaran.
  void _goToPayment() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_tanggalPengiriman == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan pilih tanggal pengiriman.')),
      );
      return;
    }

    if (_isSewaProduct() && _tanggalKembali == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tanggal pengembalian belum tersedia.')),
      );
      return;
    }

    final ongkir = _hitungOngkir();
    final subtotal = _productSubtotal();
    final total = _totalAmount();

    final dataPesanan = {
      'product_id': _productId(),
      'nama_produk': _productName(),
      'kategori': _productCategory(),
      'jenis_transaksi': _isSewaProduct() ? 'Sewa' : 'Jual',
      'jumlah': _jumlah,
      'durasi_hari': _isSewaProduct() ? _lamaSewa : 1,
      'jarak_pengiriman_km': _jarakKm,
      'ongkir': ongkir,
      'tanggal_pengiriman': _tanggalPengirimanController.text,
      'tanggal_kembali': _isSewaProduct()
          ? _tanggalKembaliController.text
          : null,
      'subtotal': subtotal,
      'items': [
        {
          'id': _productId(),
          'product_id': _productId(),
          'nama_produk': _productName(),
          'name': _productName(),
          'kategori': _productCategory(),
          'category': _productCategory(),
          'price': _unitPrice(),
          'harga': _unitPrice(),
          'quantity': _jumlah,
          'jumlah': _jumlah,
          'durasi_hari': _isSewaProduct() ? _lamaSewa : 1,
        },
      ],
    };

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PaymentScreen(
          product: widget.product,
          nama: _namaController.text.trim(),
          whatsapp: _whatsappController.text.trim(),
          alamat: _alamatController.text.trim(),
          tanggal: _tanggalPengirimanController.text,
          layanan: _layananPengiriman,
          catatan: _catatanController.text.trim(),
          ongkir: ongkir,
          total: total,
          durasiHari: _isSewaProduct() ? _lamaSewa : 1,
          tanggalKembali: _isSewaProduct()
              ? _tanggalKembaliController.text
              : null,
          orderData: dataPesanan,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _namaController.dispose();
    _whatsappController.dispose();
    _alamatController.dispose();
    _catatanController.dispose();
    _jarakController.dispose();
    _tanggalPengirimanController.dispose();
    _tanggalKembaliController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSewa = _isSewaProduct();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Catat Pesanan Baru',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: warnaUtama,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Informasi produk.
              Card(
                elevation: 2,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: _productImage().isNotEmpty
                            ? Image.asset(
                                _productImage(),
                                width: 85,
                                height: 85,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) {
                                  return _gambarPengganti();
                                },
                              )
                            : _gambarPengganti(),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _productName(),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              _productCategory(),
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              _formatRupiah(_unitPrice()),
                              style: TextStyle(
                                color: warnaUtama,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              isSewa ? 'Harga per hari' : 'Harga produk',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 22),

              _judulBagian('Data Pelanggan'),

              _inputTeks(
                controller: _namaController,
                label: 'Nama Pelanggan',
                icon: Icons.person_outline,
                wajib: true,
              ),

              _inputTeks(
                controller: _whatsappController,
                label: 'Nomor WhatsApp',
                icon: Icons.phone_outlined,
                wajib: true,
                keyboardType: TextInputType.phone,
              ),

              const SizedBox(height: 18),

              _judulBagian('Detail Pesanan'),

              // Jumlah produk.
              _judulInput('Jumlah Produk'),
              Row(
                children: [
                  _tombolJumlah(
                    icon: Icons.remove,
                    onTap: () {
                      if (_jumlah > 1) {
                        setState(() {
                          _jumlah--;
                        });
                      }
                    },
                  ),
                  Container(
                    width: 65,
                    alignment: Alignment.center,
                    child: Text(
                      '$_jumlah',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  _tombolJumlah(
                    icon: Icons.add,
                    onTap: () {
                      setState(() {
                        _jumlah++;
                      });
                    },
                  ),
                ],
              ),

              if (isSewa) ...[
                const SizedBox(height: 16),
                _judulInput('Lama Sewa (Hari)'),
                Row(
                  children: [
                    _tombolJumlah(
                      icon: Icons.remove,
                      onTap: () {
                        if (_lamaSewa > 1) {
                          setState(() {
                            _lamaSewa--;
                          });
                          _perbaruiTanggalKembali();
                        }
                      },
                    ),
                    Container(
                      width: 65,
                      alignment: Alignment.center,
                      child: Text(
                        '$_lamaSewa',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    _tombolJumlah(
                      icon: Icons.add,
                      onTap: () {
                        setState(() {
                          _lamaSewa++;
                        });
                        _perbaruiTanggalKembali();
                      },
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 18),

              // Tanggal pengiriman.
              _judulInput(isSewa ? 'Tanggal Mulai Sewa' : 'Tanggal Pengiriman'),
              TextFormField(
                controller: _tanggalPengirimanController,
                readOnly: true,
                onTap: _pilihTanggalPengiriman,
                decoration: _dekorasiInput(
                  'Pilih tanggal',
                  Icons.calendar_month_outlined,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Tanggal harus dipilih';
                  }
                  return null;
                },
              ),

              if (isSewa) ...[
                const SizedBox(height: 14),
                _judulInput('Tanggal Pengembalian'),
                TextFormField(
                  controller: _tanggalKembaliController,
                  readOnly: true,
                  decoration: _dekorasiInput(
                    'Tanggal pengembalian otomatis',
                    Icons.event_available_outlined,
                  ),
                ),
              ],

              const SizedBox(height: 22),

              _judulBagian('Pengiriman'),

              DropdownButtonFormField<String>(
                initialValue: _layananPengiriman,
                decoration: _dekorasiInput(
                  'Pilih layanan pengiriman',
                  Icons.local_shipping_outlined,
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'Ambil di Toko (Self Pick-up)',
                    child: Text('Ambil di Toko (Self Pick-up)'),
                  ),
                  DropdownMenuItem(
                    value: 'Kurir Toko',
                    child: Text('Kurir Toko'),
                  ),
                  DropdownMenuItem(
                    value: 'Dikirim Ekspedisi',
                    child: Text('Dikirim Ekspedisi'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _layananPengiriman = value;

                      if (value == 'Ambil di Toko (Self Pick-up)') {
                        _jarakKm = 0;
                        _jarakController.clear();
                      }
                    });
                  }
                },
              ),

              if (_needsAddress()) ...[
                const SizedBox(height: 14),
                _inputTeks(
                  controller: _alamatController,
                  label: 'Alamat Lengkap',
                  icon: Icons.location_on_outlined,
                  wajib: true,
                  maxLines: 3,
                ),
              ],

              if (_layananPengiriman == 'Kurir Toko') ...[
                const SizedBox(height: 14),
                _judulInput('Jarak Pengiriman (KM)'),
                TextFormField(
                  controller: _jarakController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  decoration: _dekorasiInput(
                    'Masukkan jarak dalam KM',
                    Icons.route_outlined,
                  ),
                  onChanged: (value) {
                    setState(() {
                      _jarakKm = double.tryParse(value) ?? 0;
                    });
                  },
                  validator: (value) {
                    if (_layananPengiriman == 'Kurir Toko' &&
                        (value == null || value.isEmpty)) {
                      return 'Jarak pengiriman harus diisi';
                    }

                    if (_jarakKm < 0) {
                      return 'Jarak tidak boleh negatif';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 6),
                Text(
                  '7 KM pertama gratis. Setiap tambahan 7 KM dikenakan Rp5.000.',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ],

              if (_layananPengiriman == 'Dikirim Ekspedisi') ...[
                const SizedBox(height: 6),
                Text(
                  'Ongkos kirim ekspedisi sebesar Rp20.000.',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ],

              const SizedBox(height: 18),

              _judulInput('Catatan Pesanan'),
              TextFormField(
                controller: _catatanController,
                maxLines: 3,
                decoration: _dekorasiInput(
                  'Tambahkan catatan jika ada',
                  Icons.edit_note,
                ),
              ),

              const SizedBox(height: 22),

              // Rincian pembayaran.
              _judulBagian('Rincian Pembayaran'),

              Card(
                color: Colors.white,
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _barisHarga('Harga Produk', _formatRupiah(_unitPrice())),
                      const SizedBox(height: 10),
                      _barisHarga('Jumlah Produk', '$_jumlah'),
                      if (isSewa) ...[
                        const SizedBox(height: 10),
                        _barisHarga('Lama Sewa', '$_lamaSewa hari'),
                      ],
                      const Divider(height: 24),
                      _barisHarga(
                        'Subtotal',
                        _formatRupiah(_productSubtotal()),
                      ),
                      const SizedBox(height: 10),
                      _barisHarga(
                        'Ongkos Kirim',
                        _formatRupiah(_hitungOngkir()),
                      ),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Pembayaran',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            _formatRupiah(_totalAmount()),
                            style: TextStyle(
                              color: warnaUtama,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Tombol pembayaran.
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _goToPayment,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: warnaUtama,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Lanjut ke Pembayaran',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _gambarPengganti() {
    return Container(
      width: 85,
      height: 85,
      color: Colors.pink[50],
      child: Icon(Icons.local_florist, color: warnaUtama, size: 35),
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

  Widget _judulInput(String judul) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        judul,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    );
  }

  Widget _inputTeks({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool wajib = false,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: _dekorasiInput(label, icon),
        validator: (value) {
          if (wajib && (value == null || value.trim().isEmpty)) {
            return '$label harus diisi';
          }

          return null;
        },
      ),
    );
  }

  InputDecoration _dekorasiInput(String label, IconData icon) {
    return InputDecoration(
      hintText: label,
      prefixIcon: Icon(icon, color: warnaUtama),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: warnaUtama, width: 1.5),
      ),
    );
  }

  Widget _tombolJumlah({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.pink[50],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: warnaUtama),
      ),
    );
  }

  Widget _barisHarga(String judul, String nilai) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(judul, style: TextStyle(color: Colors.grey[700])),
        Text(nilai, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }
}
