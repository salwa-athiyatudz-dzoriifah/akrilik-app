# Panduan Foto Produk

Folder yang dipakai untuk menyimpan foto produk:

- assets/images/
- assets/images/produk/

Cara penggunaan:
1. Simpan file foto Anda di folder `assets/images/produk/`
2. Nama file harus sesuai dengan path yang dipakai di kode, misalnya:
   - assets/images/produk/papan_akrilik_kubah_pink.jpg
3. Setelah file ditambah, update path di data produk di file `lib/screens/home_screen.dart`.

Contoh:

```dart
{
  'id': '1',
  'name': 'Papan Akrilik Kubah Pink',
  'category': 'Papan Akrilik',
  'price': 75000,
  'type': 'Sewa',
  'image': 'assets/images/produk/papan_akrilik_kubah_pink.jpg',
  'icon': Icons.filter_frames,
}
```

Tips:
- Gunakan format JPG atau PNG
- Nama file harus sederhana dan konsisten
- Untuk mengganti foto, cukup ganti file di folder tersebut dan ubah path-nya di data produk
- Anda tidak perlu mengubah struktur aplikasi jika hanya ingin ganti foto

Catatan:
- Pastikan file sudah ada di folder asset sebelum dipakai
- Setelah menambahkan file baru, lakukan hot reload atau restart aplikasi
