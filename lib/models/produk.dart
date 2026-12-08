class Produk {
  final String _id;
  final String _name;
  final String _category;
  final int _price;
  final String _image;
  final String _description;
  late int _stock;

  // ignore: prefer_initializing_formals
  Produk({
    required String id,
    required String name,
    required String category,
    required int price,
    required String image,
    required String description,
    int stock = 0,
  }) : _id = id,
       _name = name,
       _category = category,
       _price = price,
       _image = image,
       _description = description {
    if (price < 0) {
      throw ArgumentError('Harga produk tidak boleh negatif.');
    }

    if (stock < 0) {
      throw ArgumentError('Stok produk tidak boleh negatif.');
    }

    _stock = stock;
  }

  String get id => _id;
  String get name => _name;
  String get category => _category;
  int get price => _price;
  String get image => _image;
  String get description => _description;
  int get stock => _stock;

  bool get isAvailable => _stock > 0;

  bool get isSewa {
    final combined = '$_category $_name'.toLowerCase();
    return combined.contains('sewa') || combined.contains('akrilik');
  }

  void tambahStok(int jumlah) {
    if (jumlah <= 0) return;
    _stock += jumlah;
  }

  void kurangiStok(int jumlah) {
    if (jumlah <= 0) return;

    if (_stock - jumlah < 0) {
      _stock = 0;
      return;
    }

    _stock -= jumlah;
  }

  factory Produk.fromMap(Map<String, dynamic> map) {
    final rawPrice = map['price'] ?? map['harga'] ?? 0;
    final rawStock = map['stock'] ?? map['stok'] ?? 0;

    return Produk(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? map['nama'] ?? '').toString(),
      category: (map['category'] ?? map['kategori'] ?? '').toString(),
      price: rawPrice is num
          ? rawPrice.toInt()
          : int.tryParse(rawPrice.toString()) ?? 0,
      image: (map['image'] ?? map['gambar'] ?? '').toString(),
      description: (map['description'] ?? map['deskripsi'] ?? '').toString(),
      stock: rawStock is num
          ? rawStock.toInt()
          : int.tryParse(rawStock.toString()) ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': _id,
      'name': _name,
      'category': _category,
      'price': _price,
      'image': _image,
      'description': _description,
      'stock': _stock,
    };
  }
}
