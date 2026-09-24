import 'package:flutter/material.dart';

class CartData {
  static final ValueNotifier<List<Map<String, dynamic>>> cart =
      ValueNotifier<List<Map<String, dynamic>>>([]);

  static void addProduct(Map<String, dynamic> product) {
    final existingIndex = cart.value.indexWhere(
      (item) => item['id'] == product['id'],
    );

    if (existingIndex != -1) {
      final current = cart.value[existingIndex];
      final quantity = (current['quantity'] as int?) ?? 1;
      current['quantity'] = quantity + 1;
      cart.value = [...cart.value];
      return;
    }

    cart.value = [
      ...cart.value,
      {...product, 'quantity': 1},
    ];
  }

  static void increaseProduct(dynamic id) {
    final index = cart.value.indexWhere((item) => item['id'] == id);
    if (index == -1) return;

    final current = cart.value[index];
    current['quantity'] = ((current['quantity'] as int?) ?? 1) + 1;
    cart.value = [...cart.value];
  }

  static void decreaseProduct(dynamic id) {
    final index = cart.value.indexWhere((item) => item['id'] == id);
    if (index == -1) return;

    final current = cart.value[index];
    final quantity = ((current['quantity'] as int?) ?? 1) - 1;

    if (quantity <= 0) {
      removeProduct(id);
      return;
    }

    current['quantity'] = quantity;
    cart.value = [...cart.value];
  }

  static void removeProduct(dynamic id) {
    cart.value = cart.value.where((item) => item['id'] != id).toList();
  }

  static int getTotal() {
    int total = 0;

    for (final item in cart.value) {
      final price = (item['price'] as num?)?.toInt() ?? 0;
      final quantity = (item['quantity'] as int?) ?? 1;
      total += price * quantity;
    }

    return total;
  }
}
