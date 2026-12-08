
import 'package:flutter/material.dart';
import 'database/database_helper.dart';

class CartData {
  static final ValueNotifier<List<Map<String, dynamic>>> cart =
      ValueNotifier<List<Map<String, dynamic>>>([]);

  // MENAMBAHKAN PRODUK KE KERANJANG
  static Future<void> addProduct(
    Map<String, dynamic> product,
  ) async {
    final dbProducts =
        await DatabaseHelper.instance.getAllProducts();

    final result = dbProducts.where(
      (item) => item['id'].toString() ==
          product['id'].toString(),
    );

    if (result.isEmpty) {
      throw Exception('Produk tidak ditemukan');
    }

    final produkDatabase = result.first;
    final stok = produkDatabase['stock'] as int;

    final index = cart.value.indexWhere(
      (item) => item['id'].toString() ==
          product['id'].toString(),
    );

    final jumlahSaatIni = index == -1
        ? 0
        : cart.value[index]['quantity'] as int;

    if (jumlahSaatIni + 1 > stok) {
      throw Exception(
        stok <= 0
            ? 'Stok produk sedang habis'
            : 'Stok produk tidak mencukupi',
      );
    }

    if (index != -1) {
      final updated = [...cart.value];

      updated[index] = {
        ...updated[index],
        'quantity': jumlahSaatIni + 1,
      };

      cart.value = updated;
    } else {
      cart.value = [
        ...cart.value,
        {
          ...produkDatabase,
          'quantity': 1,
        },
      ];
    }
  }

  // MENAMBAH JUMLAH PRODUK
  static Future<void> increaseProduct(dynamic id) async {
    final index = cart.value.indexWhere(
      (item) => item['id'].toString() == id.toString(),
    );

    if (index == -1) return;

    final dbProducts =
        await DatabaseHelper.instance.getAllProducts();

    final result = dbProducts.where(
      (item) => item['id'].toString() == id.toString(),
    );

    if (result.isEmpty) {
      throw Exception('Produk tidak ditemukan');
    }

    final stok = result.first['stock'] as int;
    final jumlahSaatIni =
        cart.value[index]['quantity'] as int;

    if (jumlahSaatIni + 1 > stok) {
      throw Exception('Stok produk tidak mencukupi');
    }

    final updated = [...cart.value];

    updated[index] = {
      ...updated[index],
      'quantity': jumlahSaatIni + 1,
    };

    cart.value = updated;
  }

  // MENGURANGI JUMLAH PRODUK
  static void decreaseProduct(dynamic id) {
    final index = cart.value.indexWhere(
      (item) => item['id'].toString() == id.toString(),
    );

    if (index == -1) return;

    final updated = [...cart.value];

    final quantity =
        (updated[index]['quantity'] as int) - 1;

    if (quantity <= 0) {
      updated.removeAt(index);
    } else {
      updated[index] = {
        ...updated[index],
        'quantity': quantity,
      };
    }

    cart.value = updated;
  }

  // MENGHAPUS PRODUK DARI KERANJANG
  static void removeProduct(dynamic id) {
    cart.value = cart.value
        .where(
          (item) => item['id'].toString() != id.toString(),
        )
        .toList();
  }

  // MENGHITUNG TOTAL BELANJA
  static int getTotal() {
    int total = 0;

    for (final item in cart.value) {
      total +=
          (item['price'] as num).toInt() *
          (item['quantity'] as int);
    }

    return total;
  }

  // MENGOSONGKAN KERANJANG
  static void clearCart() {
    cart.value = [];
  }
}
