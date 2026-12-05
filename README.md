# SehatKu Harian

Aplikasi mobile Flutter untuk melacak kebiasaan sehat harian (target minum air, olahraga, tidur, dan kebiasaan kustom), melihat evaluasi capaian mingguan (7 hari terakhir), serta mencari informasi nilai gizi makanan melalui REST API publik.

## Anggota Kelompok 2

| No | Nama Mahasiswa | NIM |
| --- | --- | --- |
| 1 | Claresta Nila Kusuma | *(24051130083)* |
| 2 | Pramudya Tien Meylandri | *(24051130088)* |
| 3 | Naufal Hanif R | *(24051130106)* |

## Fitur Utama

- **Onboarding & Autentikasi:** Pengenalan singkat dengan maskot Minti, serta registrasi, login, dan logout menggunakan **Firebase Authentication**.
- **Setup & Profil Kesehatan:** Penyimpanan profil pengguna dan target harian (air, kalori, olahraga, jam tidur) di **Cloud Firestore** dengan cache lokal di **SharedPreferences**.
- **Beranda Dashboard & 4 Modul Wellness:** Pencatatan cepat hidrasi (`+250 ml` / `+500 ml`), olahraga, tidur & mood, serta **Evaluasi Mingguan (7 hari)**.
- **Pelacak Kebiasaan (CRUD):** Tambah, lihat, ubah, hapus target kebiasaan dan catat progres harian dengan sinkronisasi **Cloud Firestore** dan cache lokal **SQLite (`sqflite`)**.
- **Cek Nilai Gizi Makanan (REST API):** Pencarian produk makanan dan informasi nilai gizi per 100 g melalui **Open Food Facts API** (HTTPS).

## Cara Menjalankan Aplikasi

1. Pastikan Flutter SDK (versi stabil dengan Dart null safety) dan Android Emulator / perangkat Android sudah siap.
2. Pastikan konfigurasi klien Firebase (`lib/firebase_options.dart` dan `android/app/google-services.json`) sudah tersedia di proyek.
3. Jalankan perintah berikut di terminal:

```shell
flutter pub get
flutter run
```

## Akun Uji

Gunakan akun uji berikut (atau buat akun baru melalui halaman **Registrasi**):

- **Email:** `*(isi email akun uji)*`
- **Kata Sandi:** `*(isi kata sandi akun uji)*`

## Dokumentasi REST API & Konfigurasi

- **Layanan:** Open Food Facts API (publik, tanpa kunci API / API key).
- **Endpoint:** `https://world.openfoodfacts.org/cgi/search.pl`
- **File Konfigurasi:** `lib/config/api_config.dart` (menyimpan host, path, timeout 15 detik, user-agent, dan field `apiKey` kosong sebagai dokumentasi).
- **Catatan:** Pencarian gizi memerlukan koneksi internet; ketersediaan nilai gizi bergantung pada data produk di Open Food Facts.

## Tabel Pemetaan Modul ke File dan Layar

| Modul | Implementasi di Aplikasi | File Utama | Layar Terkait |
| --- | --- | --- | --- |
| **Job 1: Pengenalan Flutter** | Struktur folder `lib/` terpisah rapi (`config`, `database`, `models`, `providers`, `screens`, `services`, `utils`, `widgets`) dan panduan `README.md` | `pubspec.yaml`, `lib/main.dart`, `README.md` | Seluruh aplikasi |
| **Job 2: Dasar Dart** | Null safety, struktur data `List` & `Map`, serta fungsi bantu terpisah | `lib/utils/format_helper.dart`, `lib/utils/app_colors.dart` | Beranda, Kebiasaan, Form Kebiasaan, Cek Gizi |
| **Job 3: OOP & Asynchronous Dart** | Model `class` dengan `fromMap`, `toMap`, `fromJson`; operasi `Future` dengan `async/await` & `try-catch` | `lib/models/habit.dart`, `lib/models/daily_progress.dart`, `lib/models/health_profile.dart`, `lib/models/nutrition_product.dart` | Seluruh layar dengan data |
| **Job 4: Widget Flutter** | `MaterialApp`, `Scaffold`, `AppBar`, `StatelessWidget` & `StatefulWidget`, `Text`, `Image.asset`, `Image.network`, dan tombol | `lib/main.dart`, `lib/screens/halaman_onboarding.dart`, `lib/screens/halaman_gizi.dart` | Onboarding, Login, Beranda, Cek Gizi |
| **Job 5: Layout Dasar** | Gabungan `Row`, `Column`, `Container`, `Padding`, dan `Expanded` | `lib/screens/halaman_beranda.dart`, `lib/screens/halaman_wellness.dart`, `lib/screens/halaman_form_kebiasaan.dart` | Beranda Dashboard, Modul Wellness, Form Kebiasaan |
| **Job 6: Layout Responsif & Reusable Widget** | `ListView`, `SafeArea`, dan minimal 2 custom widget reusable | `lib/widgets/sehatku_drawer.dart`, `lib/widgets/app_brand_header.dart` | Seluruh halaman utama |
| **Job 7 & Job 11** | Validasi form input (`Form`, `TextFormField`, `validator`), tema Material 3, pengujian unit & widget (`flutter test`) | `lib/screens/halaman_login.dart`, `lib/screens/halaman_registrasi.dart`, `lib/screens/halaman_form_kebiasaan.dart`, `test/` | Login, Registrasi, Form Kebiasaan |
| **Job 8: Navigasi Multi-Halaman** | 13 named routes, `Drawer`, serta pengiriman (`arguments`) & pengembalian data antarhalaman (`Navigator.pop`) | `lib/main.dart`, `lib/widgets/sehatku_drawer.dart`, `lib/screens/halaman_kebiasaan.dart`, `lib/screens/halaman_form_kebiasaan.dart` | Semua halaman utama & Form Kebiasaan |
| **Job 9: State Management** | `ChangeNotifier` dan `MultiProvider` dipakai lintas halaman | `lib/providers/habit_provider.dart`, `lib/providers/daily_progress_provider.dart` | Beranda, Kebiasaan, Modul Wellness, Evaluasi Mingguan |
| **Job 10: Penyimpanan Data Lokal** | `SharedPreferences` untuk status onboarding & cache pengaturan target; `sqflite` (SQLite) untuk tabel `habits` & `daily_progress` | `lib/services/onboarding_service.dart`, `lib/services/profile_service.dart`, `lib/database/database_helper.dart` | Onboarding, Setup Profil, Beranda, Kebiasaan, Evaluasi Mingguan |
| **Job 12: Autentikasi & Firebase** | Registrasi, login, logout (Firebase Auth); profil kesehatan & sinkronisasi data utama di Cloud Firestore | `lib/services/auth_service.dart`, `lib/services/profile_service.dart`, `lib/services/firestore_sync_service.dart` | Login, Registrasi, Setup Profil, Beranda, Kebiasaan |
| **Integrasi REST API** | Request HTTPS via `http`, `fromJson`, `FutureBuilder`, loading, error, retry, `timeout`, dan file konfigurasi terpisah | `lib/config/api_config.dart`, `lib/services/nutrition_service.dart`, `lib/screens/halaman_gizi.dart` | Cek Gizi Makanan |

## Pengujian

```shell
flutter test
flutter analyze
flutter build apk --debug
```

## Daftar Sumber Luar

- Dokumentasi Resmi Flutter: https://docs.flutter.dev/
- Dokumentasi FlutterFire (Firebase untuk Flutter): https://firebase.google.com/docs/flutter/setup
- Open Food Facts REST API: https://world.openfoodfacts.org/data
- Paket `provider`: https://pub.dev/packages/provider
- Paket `sqflite`: https://pub.dev/packages/sqflite
- Paket `shared_preferences`: https://pub.dev/packages/shared_preferences
- Paket `http`: https://pub.dev/packages/http
