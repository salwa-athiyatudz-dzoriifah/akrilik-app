import 'dart:typed_data';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../data/products.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB('athiya_bouquet.db');
    await restoreAllProducts();
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return openDatabase(
      path,
      version: 4,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  // MIGRASI DATABASE
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        ALTER TABLE produk
        ADD COLUMN status_sewa TEXT NOT NULL DEFAULT 'tersedia'
      ''');

      await db.execute('''
        UPDATE produk
        SET stock = 1, status_sewa = 'tersedia'
        WHERE type = 'Sewa'
      ''');
    }

    if (oldVersion < 3) {
      await db.execute('''
        ALTER TABLE transaksi
        ADD COLUMN nominal_dp INTEGER NOT NULL DEFAULT 0
      ''');

      await db.execute('''
        ALTER TABLE transaksi
        ADD COLUMN sisa_bayar INTEGER NOT NULL DEFAULT 0
      ''');

      await db.execute('''
        ALTER TABLE transaksi
        ADD COLUMN whatsapp TEXT
      ''');

      await db.execute('''
        ALTER TABLE transaksi
        ADD COLUMN alamat TEXT
      ''');

      await db.execute('''
        ALTER TABLE transaksi
        ADD COLUMN jarak_pengiriman_km REAL NOT NULL DEFAULT 0
      ''');

      await db.execute('''
        ALTER TABLE pesanan
        ADD COLUMN tanggal_kembali TEXT
      ''');

      await db.execute('''
        ALTER TABLE pesanan
        ADD COLUMN durasi_hari INTEGER NOT NULL DEFAULT 1
      ''');

      await db.execute('''
        ALTER TABLE pesanan
        ADD COLUMN jarak_pengiriman_km REAL NOT NULL DEFAULT 0
      ''');
    }
    if (oldVersion < 4) {
      await db.execute('''
    ALTER TABLE produk
    ADD COLUMN image_data BLOB
  ''');
    }
  }

  // MEMBUAT TABEL DATABASE
  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE produk (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        price INTEGER NOT NULL,
        type TEXT NOT NULL,
        image TEXT,
        image_data BLOB,
        description TEXT,
        stock INTEGER NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1,
        status_sewa TEXT NOT NULL DEFAULT 'tersedia'
      )
    ''');

    await db.execute('''
      CREATE TABLE pelanggan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        whatsapp TEXT,
        alamat TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kode_transaksi TEXT NOT NULL UNIQUE,
        pelanggan_id INTEGER,
        tanggal TEXT NOT NULL,
        subtotal INTEGER NOT NULL,
        ongkir INTEGER NOT NULL DEFAULT 0,
        total INTEGER NOT NULL,
        metode_pembayaran TEXT NOT NULL,
        status_pembayaran TEXT NOT NULL,
        jumlah_dibayar INTEGER NOT NULL DEFAULT 0,
        nominal_dp INTEGER NOT NULL DEFAULT 0,
        sisa_bayar INTEGER NOT NULL DEFAULT 0,
        whatsapp TEXT,
        alamat TEXT,
        jarak_pengiriman_km REAL NOT NULL DEFAULT 0,
        FOREIGN KEY (pelanggan_id) REFERENCES pelanggan(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE detail_transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transaksi_id INTEGER NOT NULL,
        produk_id TEXT NOT NULL,
        nama_produk TEXT NOT NULL,
        harga INTEGER NOT NULL,
        jumlah INTEGER NOT NULL,
        subtotal INTEGER NOT NULL,
        FOREIGN KEY (transaksi_id) REFERENCES transaksi(id),
        FOREIGN KEY (produk_id) REFERENCES produk(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE pesanan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transaksi_id INTEGER NOT NULL,
        tanggal_pengiriman TEXT NOT NULL,
        layanan TEXT NOT NULL,
        catatan TEXT,
        status_pesanan TEXT NOT NULL DEFAULT 'Menunggu',
        tanggal_kembali TEXT,
        durasi_hari INTEGER NOT NULL DEFAULT 1,
        jarak_pengiriman_km REAL NOT NULL DEFAULT 0,
        FOREIGN KEY (transaksi_id) REFERENCES transaksi(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE stok (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        produk_id TEXT NOT NULL,
        tanggal TEXT NOT NULL,
        jenis_perubahan TEXT NOT NULL,
        jumlah INTEGER NOT NULL,
        keterangan TEXT,
        FOREIGN KEY (produk_id) REFERENCES produk(id)
      )
    ''');

    await _insertInitialProducts(db);
  }

  // MEMASUKKAN DATA PRODUK AWAL
  Future<void> _insertInitialProducts(Database db) async {
    final batch = db.batch();

    for (final product in products) {
      final isSewa = product['type'] == 'Sewa';

      batch.insert('produk', {
        'id': product['id'],
        'name': product['name'],
        'category': product['category'],
        'price': product['price'],
        'type': product['type'],
        'image': product['image'],
        'description': product['description'],
        'stock': isSewa ? 1 : 0,
        'is_active': 1,
        'status_sewa': 'tersedia',
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }

    await batch.commit(noResult: true);
  }

  // MEMBANTU MEMBACA ANGKA
  int _toInt(dynamic value, [int defaultValue = 0]) {
    if (value == null) return defaultValue;
    if (value is int) return value;
    if (value is double) return value.round();

    return int.tryParse(value.toString().replaceAll(RegExp(r'[^0-9-]'), '')) ??
        defaultValue;
  }

  double _toDouble(dynamic value, [double defaultValue = 0]) {
    if (value == null) return defaultValue;
    if (value is num) return value.toDouble();

    return double.tryParse(value.toString()) ?? defaultValue;
  }

  String _toStringValue(dynamic value, [String defaultValue = '']) {
    if (value == null) return defaultValue;
    return value.toString();
  }

  // MENAMBAHKAN PRODUK BARU
  Future<String> addProduct({
    required String name,
    required String category,
    required int price,
    required String type,
    required String description,
    required int stock,
    Uint8List? imageData,
  }) async {
    final db = await database;

    if (name.trim().isEmpty) {
      throw Exception('Nama produk harus diisi');
    }

    if (price <= 0) {
      throw Exception('Harga produk harus lebih dari 0');
    }

    if (stock < 0) {
      throw Exception('Stok tidak boleh negatif');
    }

    if (type != 'Jual' && type != 'Sewa') {
      throw Exception('Jenis produk tidak valid');
    }

    final productId = 'manual_${DateTime.now().microsecondsSinceEpoch}';

    final existing = await db.query(
      'produk',
      where: 'is_active = ? AND LOWER(TRIM(name)) = LOWER(TRIM(?))',
      whereArgs: [1, name.trim()],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      throw Exception('Produk dengan nama tersebut sudah ada');
    }

    await db.insert('produk', {
      'id': productId,
      'name': name.trim(),
      'category': category,
      'price': price,
      'type': type,
      'image': '',
      'image_data': imageData,
      'description': description.trim(),
      'stock': type == 'Sewa' ? 1 : stock,
      'is_active': 1,
      'status_sewa': 'tersedia',
    });

    return productId;
  }

  // MENGAMBIL SEMUA PRODUK AKTIF
  Future<List<Map<String, dynamic>>> getAllProducts() async {
    final db = await database;

    final rows = await db.query(
      'produk',
      where: 'is_active = ?',
      whereArgs: [1],
      orderBy: 'name ASC',
    );

    final uniqueRows = <Map<String, dynamic>>[];
    final seen = <String>{};

    for (final row in rows) {
      final name = _toStringValue(row['name']).trim().toLowerCase();
      final category = _toStringValue(row['category']).trim().toLowerCase();
      final key = '$name|$category';

      if (seen.add(key)) {
        uniqueRows.add(row);
      }
    }

    return uniqueRows;
  }

  // MEMULIHKAN PRODUK YANG DINONAKTIFKAN SEBELUMNYA
  Future<void> restoreAllProducts() async {
    final db = await database;
    await db.update(
      'produk',
      {'is_active': 1},
      where: 'is_active = ?',
      whereArgs: [0],
    );
  }

  // MENGAMBIL RINGKASAN DASHBOARD
  Future<Map<String, dynamic>> getDashboardSummary() async {
    final db = await database;

    final result = await db.rawQuery('''
      SELECT
        (
          SELECT COUNT(*)
          FROM pesanan
        ) AS total_orders,

        (
          SELECT COUNT(*)
          FROM pesanan
          WHERE LOWER(TRIM(status_pesanan)) = 'menunggu'
        ) AS waiting,

        (
          SELECT COUNT(*)
          FROM pesanan
          WHERE LOWER(TRIM(status_pesanan)) = 'diproses'
        ) AS processing,

        (
          SELECT COUNT(*)
          FROM pesanan
          WHERE LOWER(TRIM(status_pesanan)) = 'dikirim'
        ) AS shipped,

        (
          SELECT COUNT(*)
          FROM pesanan
          WHERE LOWER(TRIM(status_pesanan)) = 'selesai'
        ) AS completed,

        (
          SELECT COUNT(*)
          FROM pesanan
          WHERE LOWER(TRIM(status_pesanan)) = 'dibatalkan'
        ) AS cancelled,

        (
          SELECT COUNT(DISTINCT p.transaksi_id)
          FROM pesanan p
          INNER JOIN detail_transaksi d
            ON d.transaksi_id = p.transaksi_id
          INNER JOIN produk pr
            ON pr.id = d.produk_id
          WHERE LOWER(TRIM(pr.type)) = 'sewa'
            AND LOWER(TRIM(p.status_pesanan))
                NOT IN ('selesai', 'dibatalkan')
        ) AS active_rentals,

        (
          SELECT COUNT(DISTINCT
            CASE
              WHEN COALESCE(t.whatsapp, '') != ''
              THEN t.whatsapp
              ELSE pl.nama
            END
          )
          FROM transaksi t
          LEFT JOIN pelanggan pl
            ON pl.id = t.pelanggan_id
        ) AS total_customers,

        (
          SELECT COALESCE(SUM(jumlah_dibayar), 0)
          FROM transaksi
        ) AS total_sales
    ''');

    if (result.isEmpty) {
      return {
        'total_orders': 0,
        'waiting': 0,
        'processing': 0,
        'shipped': 0,
        'completed': 0,
        'cancelled': 0,
        'active_rentals': 0,
        'total_customers': 0,
        'total_sales': 0,
      };
    }

    return result.first;
  }

  // MENGAMBIL DAFTAR PESANAN UNTUK ADMIN

  Future<List<Map<String, dynamic>>> getSellerOrders() async {
    final db = await database;

    return await db.rawQuery('''
    SELECT
      t.id AS transaction_id,
      t.kode_transaksi,
      t.tanggal,
      t.subtotal,
      t.ongkir,
      t.total,
      t.metode_pembayaran,
      t.status_pembayaran,
      t.jumlah_dibayar,
      t.nominal_dp,
      t.sisa_bayar,
      t.whatsapp,
      t.alamat,

      COALESCE(pl.nama, '-') AS nama_pelanggan,

      p.tanggal_pengiriman,
      p.layanan,
      p.catatan,

      COALESCE(p.status_pesanan, 'Menunggu') AS status,
      COALESCE(p.status_pesanan, 'Menunggu') AS status_pesanan,

      p.tanggal_kembali,
      p.durasi_hari,
      p.jarak_pengiriman_km,

      (
        SELECT GROUP_CONCAT(d.nama_produk, ', ')
        FROM detail_transaksi d
        WHERE d.transaksi_id = t.id
      ) AS nama_produk,

      CASE
        WHEN EXISTS (
          SELECT 1
          FROM detail_transaksi d
          INNER JOIN produk pr ON pr.id = d.produk_id
          WHERE d.transaksi_id = t.id
            AND LOWER(TRIM(pr.type)) = 'sewa'
        )
        THEN 'Sewa'
        ELSE 'Jual'
      END AS jenis_produk

    FROM transaksi t

    LEFT JOIN pelanggan pl
      ON pl.id = t.pelanggan_id

    LEFT JOIN pesanan p
      ON p.transaksi_id = t.id

    ORDER BY t.id DESC
  ''');
  }

  // MENGUBAH STATUS PESANAN
  Future<void> updateOrderStatus(int transactionId, String newStatus) async {
    final db = await database;

    await db.transaction((txn) async {
      final orderResult = await txn.query(
        'pesanan',
        where: 'transaksi_id = ?',
        whereArgs: [transactionId],
        limit: 1,
      );

      if (orderResult.isEmpty) {
        throw Exception('Pesanan tidak ditemukan');
      }

      final productTypes = await txn.rawQuery(
        '''
        SELECT DISTINCT pr.type
        FROM detail_transaksi d
        INNER JOIN produk pr
          ON pr.id = d.produk_id
        WHERE d.transaksi_id = ?
        ''',
        [transactionId],
      );

      final isRental = productTypes.any(
        (item) => _toStringValue(item['type']).toLowerCase() == 'sewa',
      );

      final allowedStatuses = isRental
          ? ['Menunggu', 'Diproses', 'Selesai', 'Dibatalkan']
          : ['Diproses', 'Selesai', 'Dibatalkan'];

      if (!allowedStatuses.contains(newStatus)) {
        throw Exception('Status tidak sesuai dengan jenis pesanan');
      }

      final oldStatus = _toStringValue(orderResult.first['status_pesanan'])
          .toLowerCase();

      final statusBaru = newStatus.toLowerCase();

      final sebelumnyaBelumDitutup =
          oldStatus != 'selesai' && oldStatus != 'dibatalkan';

      final sekarangDitutup =
          statusBaru == 'selesai' || statusBaru == 'dibatalkan';

      // KEMBALIKAN PAPAN AKRILIK JIKA PESANAN SEWA
      // SELESAI ATAU DIBATALKAN.
      if (isRental && sebelumnyaBelumDitutup && sekarangDitutup) {
        final rentalProducts = await txn.rawQuery(
          '''
          SELECT DISTINCT
            pr.id,
            pr.name,
            pr.stock,
            pr.status_sewa
          FROM detail_transaksi d
          INNER JOIN produk pr
            ON pr.id = d.produk_id
          WHERE d.transaksi_id = ?
            AND pr.type = 'Sewa'
          ''',
          [transactionId],
        );

        for (final product in rentalProducts) {
          if (product['status_sewa'] == 'disewa') {
            final productId = _toStringValue(product['id']);

            await txn.update(
              'produk',
              {'stock': 1, 'status_sewa': 'tersedia'},
              where: 'id = ?',
              whereArgs: [productId],
            );

            await txn.insert('stok', {
              'produk_id': productId,
              'tanggal': DateTime.now().toIso8601String(),
              'jenis_perubahan': 'Pengembalian Sewa',
              'jumlah': 1,
              'keterangan': 'Papan dikembalikan melalui status pesanan',
            });
          }
        }
      }

      await txn.update(
        'pesanan',
        {'status_pesanan': newStatus},
        where: 'transaksi_id = ?',
        whereArgs: [transactionId],
      );
    });
  }

  // MENYIMPAN TRANSAKSI
  Future<Map<String, dynamic>> createOrder(Map<String, dynamic> payload) async {
    final db = await database;

    final orderData = payload['orderData'] is Map
        ? Map<String, dynamic>.from(payload['orderData'])
        : <String, dynamic>{};

    List<Map<String, dynamic>> items = [];

    final rawItems = payload['items'] ?? payload['produk_list'];

    if (rawItems is List) {
      items = rawItems
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    if (items.isEmpty) {
      final product = payload['product'] is Map
          ? Map<String, dynamic>.from(payload['product'])
          : orderData;

      if (product.isNotEmpty) {
        items = [
          {
            ...product,
            'quantity':
                product['quantity'] ??
                product['jumlah'] ??
                orderData['jumlah'] ??
                1,
          },
        ];
      }
    }

    if (items.isEmpty) {
      throw Exception('Produk pesanan tidak ditemukan');
    }

    final namaPelanggan = _toStringValue(
      payload['customer_name'] ?? payload['nama'],
    ).trim();

    final whatsapp = _toStringValue(payload['whatsapp']).trim();

    final alamat = _toStringValue(payload['alamat']).trim();

    if (namaPelanggan.isEmpty) {
      throw Exception('Nama pelanggan belum diisi');
    }

    final tanggalSekarang = DateTime.now().toIso8601String();

    final tanggalPengiriman = _toStringValue(
      payload['tanggal_pengiriman'] ?? orderData['tanggal_pengiriman'],
      tanggalSekarang,
    );

    final tanggalKembali = _toStringValue(
      payload['tanggal_kembali'] ?? orderData['tanggal_kembali'],
    );

    final layanan = _toStringValue(
      payload['layanan'] ?? orderData['layanan'],
      'Diambil di Toko',
    );

    final catatan = _toStringValue(payload['catatan'] ?? orderData['catatan']);

    final durasiHari = _toInt(
      payload['durasiHari'] ??
          payload['durasi_hari'] ??
          orderData['durasi_hari'],
      1,
    );

    final jarakKm = _toDouble(
      payload['jarak_pengiriman_km'] ?? orderData['jarak_pengiriman_km'],
    );

    final ongkir = _toInt(payload['ongkir'] ?? orderData['ongkir']);

    final metodePembayaran = _toStringValue(
      payload['metode_pembayaran'],
      'Belum Ditentukan',
    );

    final statusPembayaran = _toStringValue(
      payload['status_pembayaran'],
      'Belum Bayar',
    );

    final kodeTransaksi = 'ATH-${DateTime.now().millisecondsSinceEpoch}';

    return db.transaction((txn) async {
      final pelangganId = await txn.insert('pelanggan', {
        'nama': namaPelanggan,
        'whatsapp': whatsapp,
        'alamat': alamat,
      });

      int subtotalSemua = 0;

      bool adaProdukSewa = false;

      final List<Map<String, dynamic>> detailItems = [];

      for (final item in items) {
        final productId = _toStringValue(
          item['product_id'] ?? item['produk_id'] ?? item['id'],
        );

        final jumlah = _toInt(item['quantity'] ?? item['jumlah'], 1);

        if (productId.isEmpty) {
          throw Exception('ID produk tidak ditemukan');
        }

        if (jumlah <= 0) {
          throw Exception('Jumlah produk harus lebih dari 0');
        }

        final productResult = await txn.query(
          'produk',
          where: 'id = ? AND is_active = ?',
          whereArgs: [productId, 1],
          limit: 1,
        );

        if (productResult.isEmpty) {
          throw Exception('Produk $productId tidak ditemukan');
        }

        final product = productResult.first;

        final namaProduk = _toStringValue(product['name'], 'Produk');

        final harga = _toInt(product['price']);
        final jenisProduk = _toStringValue(product['type']);
        final stokSekarang = _toInt(product['stock']);

        int subtotalItem;

        if (jenisProduk == 'Sewa') {
          adaProdukSewa = true;

          if (jumlah != 1) {
            throw Exception('Papan akrilik hanya dapat disewa satu unit');
          }

          if (stokSekarang < 1 || product['status_sewa'] != 'tersedia') {
            throw Exception('$namaProduk sedang disewa atau belum tersedia');
          }

          subtotalItem = harga * durasiHari;

          await txn.update(
            'produk',
            {'stock': 0, 'status_sewa': 'disewa'},
            where: 'id = ?',
            whereArgs: [productId],
          );

          await txn.insert('stok', {
            'produk_id': productId,
            'tanggal': tanggalSekarang,
            'jenis_perubahan': 'Penyewaan',
            'jumlah': 1,
            'keterangan': 'Papan akrilik disewa',
          });
        } else {
          if (stokSekarang < jumlah) {
            throw Exception(
              'Stok $namaProduk tidak mencukupi. '
              'Stok tersedia: $stokSekarang',
            );
          }

          subtotalItem = harga * jumlah;

          await txn.update(
            'produk',
            {'stock': stokSekarang - jumlah},
            where: 'id = ?',
            whereArgs: [productId],
          );

          await txn.insert('stok', {
            'produk_id': productId,
            'tanggal': tanggalSekarang,
            'jenis_perubahan': 'Penjualan',
            'jumlah': jumlah,
            'keterangan': 'Stok berkurang karena transaksi',
          });
        }

        subtotalSemua += subtotalItem;

        detailItems.add({
          'produk_id': productId,
          'nama_produk': namaProduk,
          'harga': harga,
          'jumlah': jumlah,
          'subtotal': subtotalItem,
        });
      }

      final total = subtotalSemua + ongkir;

      int jumlahDibayar = 0;

      if (statusPembayaran == 'Lunas') {
        jumlahDibayar = total;
      } else if (statusPembayaran == 'DP (Uang Muka)') {
        jumlahDibayar = _toInt(
          payload['jumlah_bayar'] ??
              payload['jumlah_dibayar'] ??
              payload['nominal_dp'],
        );
      }

      if (jumlahDibayar < 0 || jumlahDibayar > total) {
        throw Exception('Nominal pembayaran tidak valid');
      }

      final nominalDp = statusPembayaran == 'DP (Uang Muka)'
          ? jumlahDibayar
          : 0;

      final sisaBayar = total - jumlahDibayar;

      final transaksiId = await txn.insert('transaksi', {
        'kode_transaksi': kodeTransaksi,
        'pelanggan_id': pelangganId,
        'tanggal': tanggalSekarang,
        'subtotal': subtotalSemua,
        'ongkir': ongkir,
        'total': total,
        'metode_pembayaran': metodePembayaran,
        'status_pembayaran': statusPembayaran,
        'jumlah_dibayar': jumlahDibayar,
        'nominal_dp': nominalDp,
        'sisa_bayar': sisaBayar,
        'whatsapp': whatsapp,
        'alamat': alamat,
        'jarak_pengiriman_km': jarakKm,
      });

      for (final detail in detailItems) {
        await txn.insert('detail_transaksi', {
          'transaksi_id': transaksiId,
          ...detail,
        });
      }

      // STATUS AWAL MENYESUAIKAN JENIS PESANAN.
      await txn.insert('pesanan', {
        'transaksi_id': transaksiId,
        'tanggal_pengiriman': tanggalPengiriman,
        'layanan': layanan,
        'catatan': catatan,
        'status_pesanan': adaProdukSewa ? 'Menunggu' : 'Diproses',
        'tanggal_kembali': tanggalKembali.isEmpty ? null : tanggalKembali,
        'durasi_hari': durasiHari,
        'jarak_pengiriman_km': jarakKm,
      });

      return {
        'id': transaksiId,
        'kode_transaksi': kodeTransaksi,
        'subtotal': subtotalSemua,
        'ongkir': ongkir,
        'total': total,
        'jumlah_dibayar': jumlahDibayar,
        'nominal_dp': nominalDp,
        'sisa_bayar': sisaBayar,
        'status_pembayaran': statusPembayaran,
      };
    });
  }

  // MENCATAT PELUNASAN PESANAN
  Future<void> lunasiPembayaran(int transactionId) async {
    final db = await database;

    await db.transaction((txn) async {
      final result = await txn.query(
        'transaksi',
        where: 'id = ?',
        whereArgs: [transactionId],
        limit: 1,
      );

      if (result.isEmpty) {
        throw Exception('Transaksi tidak ditemukan');
      }

      final transaksi = result.first;

      final total = _toInt(transaksi['total']);
      final sisaBayar = _toInt(transaksi['sisa_bayar']);

      if (sisaBayar <= 0) {
        throw Exception('Pesanan ini sudah lunas');
      }

      await txn.update(
        'transaksi',
        {
          'status_pembayaran': 'Lunas',
          'jumlah_dibayar': total,
          'sisa_bayar': 0,
        },
        where: 'id = ?',
        whereArgs: [transactionId],
      );
    });
  }

  // MENGUBAH STOK BUKET DENGAN JUMLAH AKHIR
  Future<void> updateStokBuket(String id, int jumlah) async {
    final db = await database;

    if (jumlah < 0) {
      throw Exception('Stok tidak boleh negatif');
    }

    await db.transaction((txn) async {
      final result = await txn.query(
        'produk',
        where: 'id = ? AND type = ?',
        whereArgs: [id, 'Jual'],
      );

      if (result.isEmpty) {
        throw Exception('Produk buket tidak ditemukan');
      }

      final stokLama = _toInt(result.first['stock']);

      await txn.update(
        'produk',
        {'stock': jumlah},
        where: 'id = ?',
        whereArgs: [id],
      );

      final selisih = jumlah - stokLama;

      if (selisih != 0) {
        await txn.insert('stok', {
          'produk_id': id,
          'tanggal': DateTime.now().toIso8601String(),
          'jenis_perubahan': 'Penyesuaian Admin',
          'jumlah': selisih.abs(),
          'keterangan': selisih > 0 ? 'Penambahan stok' : 'Pengurangan stok',
        });
      }
    });
  }

  // MENAMBAH ATAU MENGURANGI STOK
  Future<void> changeStock({
    required String productId,
    required int change,
    required String kind,
    String? note,
  }) async {
    final db = await database;

    if (change == 0) return;

    await db.transaction((txn) async {
      final result = await txn.query(
        'produk',
        where: 'id = ?',
        whereArgs: [productId],
      );

      if (result.isEmpty) {
        throw Exception('Produk tidak ditemukan');
      }

      final product = result.first;

      if (product['type'] == 'Sewa') {
        throw Exception('Stok papan akrilik tidak boleh diubah manual');
      }

      final stokLama = _toInt(product['stock']);
      final stokBaru = stokLama + change;

      if (stokBaru < 0) {
        throw Exception('Stok tidak boleh kurang dari 0');
      }

      await txn.update(
        'produk',
        {'stock': stokBaru},
        where: 'id = ?',
        whereArgs: [productId],
      );

      await txn.insert('stok', {
        'produk_id': productId,
        'tanggal': DateTime.now().toIso8601String(),
        'jenis_perubahan': kind,
        'jumlah': change.abs(),
        'keterangan': note ?? 'Perubahan stok oleh admin',
      });
    });
  }

  // MENGEMBALIKAN PAPAN AKRILIK SETELAH SEWA
  Future<void> kembalikanPapanAkrilik(String id) async {
    final db = await database;

    await db.transaction((txn) async {
      final result = await txn.query(
        'produk',
        where: 'id = ? AND type = ?',
        whereArgs: [id, 'Sewa'],
      );

      if (result.isEmpty) {
        throw Exception('Papan tidak ditemukan');
      }

      if (result.first['status_sewa'] != 'disewa') {
        throw Exception('Papan tidak sedang disewa');
      }

      await txn.update(
        'produk',
        {'stock': 1, 'status_sewa': 'tersedia'},
        where: 'id = ?',
        whereArgs: [id],
      );

      await txn.insert('stok', {
        'produk_id': id,
        'tanggal': DateTime.now().toIso8601String(),
        'jenis_perubahan': 'Pengembalian Sewa',
        'jumlah': 1,
        'keterangan': 'Papan dikembalikan',
      });
    });
  }

  // MENUTUP DATABASE
  Future<void> closeDatabase() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
