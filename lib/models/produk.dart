class Produk {
  final String _id;
  final String _name;
  final String _category;
  final int _price;
  final String _image;
  final String _description;
  late int _stock;

  Produk({
    required this._id,
    required this._name,
    required this._category,
    required this._price,
    required this._image,
    required this._description,
    int stock = 0,
  }) {
    _stock = stock;
    if (_price < 0) {
      throw ArgumentError('Harga produk tidak boleh negatif.');
    }
    if (_stock < 0) {
      throw ArgumentError('Stok produk tidak boleh negatif.');
    }
  }

  String get id => _id;
  String get name => _name;
  String get category => _category;
  int get price => _price;
  String get image => _image;
  String get description => _description;
  int get stock => _stock;

  bool get isAvailable => _stock > 0;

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
