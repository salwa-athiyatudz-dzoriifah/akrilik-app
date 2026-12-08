// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bucket_akrilik_app/screens/products_detail_screen.dart';

void main() {
  testWidgets('DetailProdukScreen renders product info', (
    WidgetTester tester,
  ) async {
    final product = {
      'id': '1',
      'name': 'Buket Bunga Mawar Fresh',
      'category': 'Buket',
      'price': 150000,
      'image': 'assets/images/default/default_product.jpg',
      'description': 'Buket mawar fresh dengan desain elegan dan harum.',
      'type': 'Jual',
      'icon': Icons.local_florist,
    };

    await tester.pumpWidget(
      MaterialApp(home: DetailProdukScreen(product: product)),
    );

    expect(find.text('Buket Bunga Mawar Fresh'), findsOneWidget);
    expect(find.text('Buket'), findsOneWidget);
    expect(find.textContaining('150.000'), findsOneWidget);
  });
}
