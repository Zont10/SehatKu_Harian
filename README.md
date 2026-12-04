# SehatKu Harian

Aplikasi Flutter untuk mencatat kebiasaan sehat harian dan melihat informasi gizi
produk makanan.

## Fitur

- Login dan registrasi menggunakan Firebase Authentication.
- Profil pengguna (nama, email, dan telepon) disimpan di Cloud Firestore.
- CRUD target kebiasaan dan progres harian menggunakan SQLite dan Provider.
- Pencarian produk dan kandungan gizi per 100 g melalui Open Food Facts.
- Navigasi menggunakan named routes dan Drawer.

## Menjalankan aplikasi

Pastikan Firebase Android telah dikonfigurasi untuk proyek ini, lalu jalankan:

```shell
flutter pub get
flutter run
```

Pencarian gizi memerlukan koneksi internet. Hasilnya bergantung pada data yang
tersedia di Open Food Facts; sebagian produk mungkin tidak memiliki nilai gizi.

## Pengujian

```shell
flutter test
flutter analyze
flutter build apk --debug
```
