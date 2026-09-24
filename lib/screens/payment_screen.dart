import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class PaymentScreen extends StatefulWidget {
  final Map<String, dynamic> product;

  final String nama;
  final String whatsapp;
  final String alamat;
  final String tanggal;
  final String layanan;
  final String catatan;

  final int ongkir;
  final int total;

  const PaymentScreen({
    super.key,
    required this.product,
    required this.nama,
    required this.whatsapp,
    required this.alamat,
    required this.tanggal,
    required this.layanan,
    required this.catatan,
    required this.ongkir,
    required this.total,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String metode = 'QRIS';

  // Payment account details (update with real data)
  static const String qrisNote =
      'Pindai QRIS berikut untuk transfer ke rekening saya';
  static const String bankName = 'BRI';
  static const String bankAccountNumber = '640001048740533';
  static const String bankAccountHolder = 'Salwa Athiyatudz Dzoriifah';

  String formatRupiah(int harga) {
    return 'Rp ${harga.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]}.')}';
  }

  // QR server endpoint - replace with your real server URL that returns
  // either JSON { "url": "https://..." } or raw image bytes
  static const String _qrServerUrl = 'https://example.com/api/qr';

  // QR fetch state
  String? _qrImageUrl;
  Uint8List? _qrImageBytes;
  bool _isLoadingQr = false;
  String? _qrError;

  @override
void initState() {
  super.initState();
  _loadLocalQrAsset();
}

  Future<void> _fetchQrImage() async {
    setState(() {
      _isLoadingQr = true;
      _qrError = null;
      _qrImageUrl = null;
      _qrImageBytes = null;
    });

    try {
      final uri = Uri.parse(
        '$_qrServerUrl?account=$bankAccountNumber&amount=${widget.total}',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        final contentType = res.headers['content-type'] ?? '';

        if (contentType.contains('application/json')) {
          final body = json.decode(res.body) as Map<String, dynamic>;
          final url = body['url'] as String?;
          if (url != null && url.isNotEmpty) {
            setState(() {
              _qrImageUrl = url;
            });
          } else {
            setState(() {
              _qrError = 'Server tidak mengembalikan URL QR';
            });
          }
        } else {
          // assume binary image data
          setState(() {
            _qrImageBytes = res.bodyBytes;
          });
        }
      } else {
        setState(() {
          if (_qrImageBytes == null && _qrImageUrl == null) {
            _qrError = 'Gagal memuat QR (status ${res.statusCode})';
          }
        });
      }
    } catch (e) {
      setState(() {
        if (_qrImageBytes == null && _qrImageUrl == null) {
          _qrError = 'Terjadi kesalahan saat mengambil QR';
        }
      });
    } finally {
      setState(() {
        _isLoadingQr = false;
      });
    }
  }

  // Try loading local QR asset (jpg then png) from bundled assets
  Future<void> _loadLocalQrAsset() async {
    if (_qrImageBytes != null || _qrImageUrl != null) return;

    // On web the asset loader prefixes 'assets/' so passing 'assets/...' becomes 'assets/assets/...'.
    // Use paths relative to the assets directory (without leading 'assets/') so the final
    // URL becomes 'assets/images/...'.
    const candidates = ['assets/images/qrs/qr_user.jpg'];

    for (final path in candidates) {
      try {
        final data = await rootBundle.load(path);
        if (data.lengthInBytes > 0) {
          setState(() {
            _qrImageBytes = data.buffer.asUint8List();
            _qrError = null;
          });
          return;
        }
      } catch (_) {
        // ignore and try next
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pembayaran'),

        backgroundColor: Colors.pinkAccent,

        foregroundColor: Colors.white,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Text(
              'Ringkasan Pembayaran',

              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 15),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      widget.product['name'],

                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),

                    const SizedBox(height: 15),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,

                      children: [
                        const Text('Harga Produk'),

                        Text(formatRupiah(widget.product['price'])),
                      ],
                    ),

                    const SizedBox(height: 8),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,

                      children: [
                        const Text('Ongkos Kirim'),

                        Text(formatRupiah(widget.ongkir)),
                      ],
                    ),

                    const Divider(height: 25),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,

                      children: [
                        const Text(
                          'Total',

                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),

                        Text(
                          formatRupiah(widget.total),

                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                            color: Colors.pinkAccent,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              'Metode Pembayaran',

              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            // ignore: deprecated_member_use
            RadioListTile<String>(
              value: 'QRIS',

              groupValue: metode,

              onChanged: (value) {
                setState(() {
                  metode = value!;
                });
              },

              title: const Text('QRIS'),

              secondary: const Icon(Icons.qr_code, color: Colors.pinkAccent),
            ),

            // ignore: deprecated_member_use
            RadioListTile<String>(
              value: 'Transfer Bank',

              groupValue: metode,

              onChanged: (value) {
                setState(() {
                  metode = value!;
                });
              },

              title: const Text('Transfer Bank'),

              secondary: const Icon(
                Icons.account_balance,
                color: Colors.pinkAccent,
              ),
            ),

            // ignore: deprecated_member_use
            RadioListTile<String>(
              value: 'Bayar di Toko',

              groupValue: metode,

              // only allow "Bayar di Toko" if layanan is 'Ambil di Toko'
              onChanged: widget.layanan == 'Ambil di Toko'
                  ? (value) {
                      setState(() {
                        metode = value!;
                      });
                    }
                  : null,

              title: const Text('Bayar di Toko'),

              secondary: const Icon(Icons.store, color: Colors.pinkAccent),
            ),

            if (widget.layanan != 'Ambil di Toko')
              Padding(
                padding: const EdgeInsets.only(left: 16, top: 6, bottom: 6),
                child: Text(
                  'Opsi "Bayar di Toko" hanya tersedia jika memilih "Ambil di Toko" sebagai layanan.',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
              ),

            const SizedBox(height: 12),

            // Method-specific details
            if (metode == 'QRIS') ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.pink.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'QRIS',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    // show QR from server (image URL or raw bytes)
                    Container(
                      width: 160,
                      height: 160,
                      color: Colors.white,
                      child: Center(
                        child: _isLoadingQr
                            ? const CircularProgressIndicator()
                            : _qrImageBytes != null
                            ? Image.memory(
                                _qrImageBytes!,
                                width: 140,
                                height: 140,
                                fit: BoxFit.contain,
                              )
                            : _qrImageUrl != null
                            ? Image.network(
                                _qrImageUrl!,
                                width: 140,
                                height: 140,
                                fit: BoxFit.contain,
                              )
                            : _qrError != null
                            ? Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.error, color: Colors.red),
                                  const SizedBox(height: 8),
                                  Text(_qrError!, textAlign: TextAlign.center),
                                  TextButton(
                                    onPressed: _fetchQrImage,
                                    child: const Text('Coba lagi'),
                                  ),
                                ],
                              )
                            : Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.qr_code,
                                    size: 64,
                                    color: Colors.pinkAccent,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'PAY|$bankAccountNumber|${widget.total}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(qrisNote),
                    const SizedBox(height: 8),
                    Text(
                      'Jumlah yang harus dibayar: ${formatRupiah(widget.total)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.pinkAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (metode == 'Transfer Bank') ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.pink.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Transfer Bank',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(bankName),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'No. Rekening: $bankAccountNumber',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text('A/N: $bankAccountHolder'),
                          ],
                        ),

                        IconButton(
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: bankAccountNumber),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Nomor rekening disalin'),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.copy,
                            color: Colors.pinkAccent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Jumlah transfer: ${formatRupiah(widget.total)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.pinkAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (metode == 'Bayar di Toko') ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.pink.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Bayar di Toko',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Silakan bayar langsung di toko saat mengambil pesanan.',
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,

              child: ElevatedButton(
                onPressed: () {
                  showDialog(
                    context: context,

                    builder: (context) {
                      return AlertDialog(
                        title: const Text('Konfirmasi'),

                        content: Text(
                          'Metode pembayaran: '
                          '$metode\n\n'
                          'Pesanan berhasil dibuat.',
                        ),

                        actions: [
                          ElevatedButton(
                            onPressed: () {
                              Navigator.pop(context);
                            },

                            child: const Text('OK'),
                          ),
                        ],
                      );
                    },
                  );
                },

                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pinkAccent,

                  foregroundColor: Colors.white,

                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),

                child: const Text('Bayar Sekarang'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
