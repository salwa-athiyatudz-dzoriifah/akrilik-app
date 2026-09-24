import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'dart:convert';

import 'payment_screen.dart';

class OrderScreen extends StatefulWidget {
  final Map<String, dynamic> product;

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

  DateTime? _tanggalPengiriman;

  String _layananPengiriman = 'Ambil di Toko';

  // =========================
  // DATA TOKO
  // =========================

  static const String alamatToko =
      'Jl. Simpang Karangjati, RT 01/RW 01, '
      'Genengan, Pakisaji, Kabupaten Malang, Jawa Timur';

  // Tarif kurir per kilometer
  static const int tarifPerKm = 2000;

  // Jarak sementara untuk simulasi
  double _jarakKm = 0;

  // Debounce timer for address input
  Timer? _debounce;

  // Geocoded coordinates
  double? _customerLat;
  double? _customerLng;

  // Geocoding UI state
  bool _isGeocoding = false;
  String? _geocodeError;

  // Store store coordinates (example: precomputed or from a config)
  // Replace with actual coordinates of the store
  static const double _storeLat = -7.9255; // example
  static const double _storeLng = 112.6285; // example

  // TODO: replace with your real Google Geocoding API key
  static const String _googleApiKey = 'REPLACE_WITH_YOUR_API_KEY';

  String formatRupiah(int price) {
    return 'Rp ${price.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}';
  }

  Future<void> pilihTanggal() async {
    final tanggal = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (tanggal != null) {
      setState(() {
        _tanggalPengiriman = tanggal;
      });
    }
  }

  String formatTanggal(DateTime tanggal) {
    return '${tanggal.day}/${tanggal.month}/${tanggal.year}';
  }

  // =========================
  // HITUNG ONGKIR
  // =========================

  int get ongkir {
    if (_layananPengiriman != 'Kurir Toko') {
      return 0;
    }

    return (_jarakKm * tarifPerKm).round();
  }

  // Haversine formula to compute distance in meters
  double _haversineDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const R = 6371000.0; // Earth radius in meters

    final dLat = _deg2rad(lat2 - lat1);
    final dLon = _deg2rad(lon2 - lon1);

    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_deg2rad(lat1)) *
            cos(_deg2rad(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return R * c;
  }

  double _deg2rad(double deg) => deg * (pi / 180.0);

  // Simple geocoding using Google Geocoding API
  Future<List<double>?> _geocodeAddress(String address) async {
    if (_googleApiKey == 'REPLACE_WITH_YOUR_API_KEY') return null;

    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/geocode/json?address=${Uri.encodeComponent(address)}&key=$_googleApiKey',
    );

    final res = await http.get(url).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) return null;

    final jsonRes = json.decode(res.body) as Map<String, dynamic>;
    if ((jsonRes['results'] as List).isEmpty) return null;

    final location = jsonRes['results'][0]['geometry']['location'];
    final lat = (location['lat'] as num).toDouble();
    final lng = (location['lng'] as num).toDouble();
    return [lat, lng];
  }

  @override
  void dispose() {
    _namaController.dispose();
    _whatsappController.dispose();
    _alamatController.dispose();
    _catatanController.dispose();
    _debounce?.cancel();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;

    final int hargaProduk = product['price'] as int;

    final int total = hargaProduk + ongkir;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Data Pemesanan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.pinkAccent,
        foregroundColor: Colors.white,
      ),

      body: Form(
        key: _formKey,

        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              // =========================
              // PRODUK
              // =========================

              const Text(
                'Produk yang Dipesan',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              Card(
                child: ListTile(
                  leading: product['image'] != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),

                          child: Image.asset(
                            product['image'],
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                          ),
                        )
                      : const Icon(
                          Icons.local_florist,
                          color: Colors.pinkAccent,
                          size: 40,
                        ),

                  title: Text(
                    product['name'],
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),

                  subtitle: Text(
                    formatRupiah(hargaProduk),
                    style: const TextStyle(
                      color: Colors.pinkAccent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 25),

              // =========================
              // DATA PEMESAN
              // =========================
              const Text(
                'Data Pemesan',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: _namaController,

                decoration: InputDecoration(
                  labelText: 'Nama Pemesan',
                  hintText: 'Masukkan nama lengkap',
                  prefixIcon: const Icon(Icons.person),

                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),

                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama pemesan wajib diisi';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _whatsappController,

                keyboardType: TextInputType.phone,

                decoration: InputDecoration(
                  labelText: 'Nomor WhatsApp',
                  hintText: '081234567890',
                  prefixIcon: const Icon(Icons.phone),

                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),

                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nomor WhatsApp wajib diisi';
                  }

                  if (value.length < 10) {
                    return 'Nomor WhatsApp tidak valid';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 16),

              // =========================
              // ALAMAT PENGIRIMAN
              // =========================
              TextFormField(
                controller: _alamatController,

                maxLines: 3,

                decoration: InputDecoration(
                  labelText: 'Alamat Pengiriman',

                  hintText: 'Masukkan alamat lengkap pelanggan',

                  prefixIcon: const Icon(Icons.location_on),

                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),

                  alignLabelWithHint: true,
                ),

                onChanged: (value) {
                  // debounce geocoding to avoid too many requests
                  _debounce?.cancel();
                  _debounce = Timer(
                    const Duration(milliseconds: 700),
                    () async {
                      final addr = value.trim();
                      if (addr.isEmpty) {
                        setState(() {
                          _jarakKm = 0;
                          _customerLat = null;
                          _customerLng = null;
                        });
                        return;
                      }

                      try {
                        setState(() {
                          _isGeocoding = true;
                          _geocodeError = null;
                        });

                        final coords = await _geocodeAddress(addr);

                        if (coords != null) {
                          _customerLat = coords[0];
                          _customerLng = coords[1];

                          final meters = _haversineDistance(
                            _storeLat,
                            _storeLng,
                            _customerLat!,
                            _customerLng!,
                          );

                          setState(() {
                            _jarakKm = meters / 1000.0;
                            _isGeocoding = false;
                          });
                        } else {
                          setState(() {
                            _jarakKm = 0;
                            _isGeocoding = false;
                            _geocodeError = 'Alamat tidak ditemukan';
                          });
                        }
                      } catch (e) {
                        setState(() {
                          _isGeocoding = false;
                          _geocodeError = 'Gagal menghitung jarak';
                        });
                      }
                    },
                  );
                },
                // show helper/error under the field
                buildCounter: null,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Alamat wajib diisi';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 20),

              // =========================
              // TANGGAL
              // =========================
              const Text(
                'Tanggal Pengiriman',

                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 8),

              InkWell(
                onTap: pilihTanggal,

                child: Container(
                  width: double.infinity,

                  padding: const EdgeInsets.all(16),

                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade400),

                    borderRadius: BorderRadius.circular(12),
                  ),

                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        color: Colors.pinkAccent,
                      ),

                      const SizedBox(width: 12),

                      Text(
                        _tanggalPengiriman == null
                            ? 'Pilih tanggal pengiriman'
                            : formatTanggal(_tanggalPengiriman!),

                        style: TextStyle(
                          fontSize: 16,

                          color: _tanggalPengiriman == null
                              ? Colors.grey
                              : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // =========================
              // LAYANAN PENGIRIMAN
              // =========================
              DropdownButtonFormField<String>(
                initialValue: _layananPengiriman,

                decoration: InputDecoration(
                  labelText: 'Layanan Pengiriman',

                  prefixIcon: const Icon(Icons.delivery_dining),

                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),

                items: const [
                  DropdownMenuItem(
                    value: 'Ambil di Toko',

                    child: Text('Ambil di Toko'),
                  ),

                  DropdownMenuItem(
                    value: 'Kurir Toko',

                    child: Text('Kurir Toko'),
                  ),

                  DropdownMenuItem(value: 'Ojol', child: Text('Ojol')),
                ],

                onChanged: (value) {
                  if (value == null) {
                    return;
                  }

                  setState(() {
                    _layananPengiriman = value;

                    // Kalau bukan kurir,
                    // jarak direset

                    if (value != 'Kurir Toko') {
                      _jarakKm = 0;
                    }
                  });
                },
              ),

              // =========================
              // INFORMASI ONGKIR
              // =========================
              if (_layananPengiriman == 'Kurir Toko') ...[
                const SizedBox(height: 20),

                Container(
                  width: double.infinity,

                  padding: const EdgeInsets.all(16),

                  decoration: BoxDecoration(
                    color: Colors.pink.shade50,

                    borderRadius: BorderRadius.circular(12),

                    border: Border.all(color: Colors.pink.shade100),
                  ),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      const Text(
                        'Pengiriman Kurir Toko',

                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      if (_isGeocoding)
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Row(
                            children: const [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              SizedBox(width: 8),
                              Text('Menghitung jarak...'),
                            ],
                          ),
                        ),

                      if (_geocodeError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            _geocodeError!,
                            style: TextStyle(color: Colors.red.shade700),
                          ),
                        ),
                      const SizedBox(height: 10),

                      const Text(
                        'Alamat toko:',

                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),

                      const SizedBox(height: 4),

                      const Text(alamatToko),

                      const SizedBox(height: 15),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,

                        children: [
                          const Text('Jarak:'),

                          Text(
                            '${_jarakKm.toStringAsFixed(1)} km',

                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,

                        children: [
                          const Text('Tarif:'),

                          Text('${formatRupiah(tarifPerKm)}/km'),
                        ],
                      ),

                      const SizedBox(height: 8),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,

                        children: [
                          const Text(
                            'Ongkos Kirim:',

                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),

                          Text(
                            formatRupiah(ongkir),

                            style: const TextStyle(
                              fontWeight: FontWeight.bold,

                              color: Colors.pinkAccent,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 15),

                      // SEMENTARA
                      // input jarak manual
                      TextFormField(
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),

                        decoration: InputDecoration(
                          labelText: 'Jarak dari toko (km)',

                          hintText: 'Contoh: 3.5',

                          prefixIcon: const Icon(Icons.route),

                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),

                        onChanged: (value) {
                          final jarak = double.tryParse(
                            value.replaceAll(',', '.'),
                          );

                          setState(() {
                            _jarakKm = jarak ?? 0;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // =========================
              // CATATAN
              // =========================
              TextFormField(
                controller: _catatanController,

                maxLines: 4,

                decoration: InputDecoration(
                  labelText: 'Catatan / Custom Produk',

                  hintText: 'Contoh: warna pink, tulisan Happy Birthday, dll.',

                  prefixIcon: const Icon(Icons.edit_note),

                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),

                  alignLabelWithHint: true,
                ),
              ),

              const SizedBox(height: 25),

              // =========================
              // RINGKASAN HARGA
              // =========================
              Container(
                width: double.infinity,

                padding: const EdgeInsets.all(16),

                decoration: BoxDecoration(
                  color: Colors.pink.shade50,

                  borderRadius: BorderRadius.circular(12),
                ),

                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,

                      children: [
                        const Text('Harga Produk'),

                        Text(formatRupiah(hargaProduk)),
                      ],
                    ),

                    const SizedBox(height: 10),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,

                      children: [
                        const Text('Ongkos Kirim'),

                        Text(formatRupiah(ongkir)),
                      ],
                    ),

                    const Divider(height: 25),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,

                      children: [
                        const Text(
                          'Total Pesanan',

                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        Text(
                          formatRupiah(total),

                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.pinkAccent,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // =========================
              // TOMBOL PEMBAYARAN
              // =========================
              SizedBox(
                width: double.infinity,

                child: ElevatedButton(
                  onPressed: () {
                    if (!_formKey.currentState!.validate()) {
                      return;
                    }

                    if (_tanggalPengiriman == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Silakan pilih tanggal pengiriman'),
                        ),
                      );

                      return;
                    }

                    Navigator.push(
                      context,

                      MaterialPageRoute(
                        builder: (context) => PaymentScreen(
                          product: product,

                          nama: _namaController.text,

                          whatsapp: _whatsappController.text,

                          alamat: _alamatController.text,

                          tanggal: formatTanggal(_tanggalPengiriman!),

                          layanan: _layananPengiriman,

                          catatan: _catatanController.text,

                          // TAMBAHAN ONGKIR
                          ongkir: ongkir,

                          total: total,
                        ),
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
                    'Lanjut Pembayaran',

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
}
