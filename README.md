# SehatKu Harian

SehatKu Harian adalah aplikasi Flutter untuk membantu pengguna memantau
kebiasaan sehat sehari-hari. Aplikasi menyediakan target hidrasi, olahraga,
tidur, mood, gizi makanan, evaluasi capaian, serta kebiasaan tambahan di luar
modul utama.

## Identitas Kelompok

**Kelompok 2**

| No. | Nama Mahasiswa | NIM |
| --- | --- | --- |
| 1 | Claresta Nila Kusuma | 24051130083 |
| 2 | Pramudya Tien Meylandri | 24051130088 |
| 3 | Naufal Hanif R | 24051130106 |

## Fitur Utama

- **Onboarding dan autentikasi**
  - Onboarding dengan maskot Minti.
  - Registrasi, login, logout, dan reset kata sandi menggunakan Firebase
    Authentication.
- **Profil kesehatan**
  - Nama panggilan, berat badan, tinggi badan, usia, jenis kelamin, fokus
    kesehatan, serta target air, kalori, olahraga, dan tidur.
  - Profil tersimpan di Cloud Firestore dan dicache secara lokal.
- **Beranda**
  - Ringkasan progres air, olahraga, tidur, makanan, dan kebiasaan tambahan.
  - Grafik riwayat capaian.
  - Akses cepat ke modul utama.
- **Hidrasi dan minum air**
  - Pencatatan air dengan tombol cepat dan jumlah kustom.
  - Status hidrasi dan maskot Minti yang berubah sesuai progres.
- **Pelacak olahraga**
  - Pilihan aktivitas olahraga, stopwatch, intensitas, durasi, dan kalori.
  - Riwayat sesi olahraga.
- **Tidur dan mood harian**
  - Pencatatan waktu tidur dan bangun.
  - Status kurang tidur, tidur ideal, atau kebanyakan tidur.
  - Enam pilihan mood: Senang, Semangat, Biasa, Sedih, Lelah, dan Stres.
  - Catatan mood opsional.
- **Cek gizi makanan**
  - Pencarian nilai gizi menggunakan Open Food Facts REST API.
  - Dataset makanan lokal sebagai fallback offline.
  - Pencatatan makanan, kalori, protein, karbohidrat, dan lemak.
- **Kebiasaan Tambahan**
  - Sembilan preset rutinitas harian di luar modul utama.
  - Form kustom menggunakan BottomSheet.
  - Progres cepat untuk satuan menit, porsi, dan kali.
  - Kebiasaan aktif tampil di Beranda.
  - Capaian kebiasaan menjadi bonus pada Evaluasi.
- **Evaluasi**
  - Tampilan keseluruhan sebagai halaman awal.
  - Filter Makanan, Minum, Tidur, Olahraga, dan Mood.
  - Periode mingguan dan bulanan.
  - Rekomendasi gaya hidup umum dari Minti.

## Teknologi dan Paket

- Flutter dan Dart dengan null safety.
- Provider dan ChangeNotifier untuk state management.
- SharedPreferences untuk status onboarding dan cache profil.
- SQLite melalui `sqflite` untuk data utama lokal.
- Firebase Authentication untuk autentikasi.
- Cloud Firestore untuk profil dan sinkronisasi data per akun.
- `http` untuk integrasi REST API.
- Material 3 dan custom widget untuk antarmuka.

## Cara Menjalankan

Pastikan Flutter SDK, Android SDK, dan emulator atau perangkat Android sudah
tersedia.

1. Pastikan konfigurasi Firebase tersedia:
   - `lib/firebase_options.dart`
   - `android/app/google-services.json`
2. Ambil dependency:

   ```shell
   flutter pub get
   ```

3. Jalankan aplikasi:

   ```shell
   flutter run
   ```

4. Untuk menjalankan pemeriksaan kode dan pengujian:

   ```shell
   flutter analyze
   flutter test
   flutter build apk --debug
   ```

## Akun Uji

Sebelum pengumpulan, isi bagian ini dengan akun Firebase yang aktif dan dapat
digunakan oleh penguji:

- **Email:** `<isi-email-akun-uji>`
- **Kata sandi:** `<isi-kata-sandi-akun-uji>`

Pengguna juga dapat membuat akun baru melalui halaman **Registrasi**.

## Integrasi REST API

Aplikasi menggunakan **Open Food Facts API** untuk mencari informasi nilai gizi
makanan.

- **Endpoint:**
  `https://world.openfoodfacts.org/cgi/search.pl`
- **Protokol:** HTTPS.
- **API key:** Tidak diperlukan karena API bersifat publik.
- **Konfigurasi:** `lib/config/api_config.dart`.
- **Service:** `lib/services/nutrition_service.dart`.
- **Model:** `lib/models/nutrition_product.dart`.
- **Penanganan jaringan:**
  - `FutureBuilder` untuk loading, data, dan error.
  - Timeout 15 detik.
  - Retry untuk HTTP 429, 502, 503, dan 504.
  - Fallback ke dataset lokal pada `assets/data/gizi_indonesia.json`.

## Penyimpanan dan Sinkronisasi Data

Data dipisahkan berdasarkan UID pengguna.

### SharedPreferences

Digunakan untuk:

- Status onboarding.
- Cache profil kesehatan.
- Cache target kesehatan.

File utama:

- `lib/services/onboarding_service.dart`
- `lib/services/profile_service.dart`

### SQLite

Digunakan sebagai penyimpanan lokal dan cache offline untuk:

- `habits`
- `habit_progress`
- `daily_progress`
- `food_logs`
- `nutrition_checks`
- `workout_sessions`

File utama:

- `lib/database/database_helper.dart`
- `lib/models/`

Database saat ini menggunakan versi **10**.

### Cloud Firestore

Struktur data utama:

```text
users/{uid}
users/{uid}/habits
users/{uid}/habit_progress
users/{uid}/daily_progress
users/{uid}/food_logs
users/{uid}/nutrition_checks
users/{uid}/workouts
```

File utama:

- `lib/services/firestore_sync_service.dart`
- `firestore.rules`

Saat offline, aplikasi tetap membaca dan menyimpan data lokal. Sinkronisasi
dilakukan ketika layanan Firestore tersedia.

## Pemetaan Modul Proyek

| Modul | Bukti Implementasi | File Utama | Layar |
| --- | --- | --- | --- |
| Job 1: Pengenalan Flutter | Struktur proyek Flutter, `README.md`, aplikasi berjalan di Android | `lib/main.dart`, `pubspec.yaml` | Seluruh aplikasi |
| Job 2: Dasar Dart | Null safety, `List`, `Map`, enum, fungsi bantu terpisah | `lib/utils/format_helper.dart`, `lib/utils/app_colors.dart` | Seluruh aplikasi |
| Job 3: OOP dan asynchronous Dart | Model class, constructor, `fromMap`, `fromJson`, `toMap`, `Future`, `async/await`, `try-catch` | `lib/models/`, `lib/services/` | Seluruh modul data |
| Job 4: Widget Flutter | `MaterialApp`, `Scaffold`, `AppBar`, `StatelessWidget`, `StatefulWidget`, `Text`, `Image`, tombol | `lib/main.dart`, `lib/screens/` | Seluruh aplikasi |
| Job 5: Layout dasar | `Row`, `Column`, `Container`, `Padding`, `Expanded`, `Stack` | `lib/screens/halaman_beranda.dart`, `lib/screens/halaman_wellness.dart` | Beranda dan Wellness |
| Job 6: Layout responsif dan reusable widget | `ListView`, `GridView`, `SafeArea`, custom widget, layout responsif | `lib/screens/halaman_kebiasaan.dart`, `lib/widgets/` | Kebiasaan dan halaman utama |
| Job 7 dan Job 11 | Validasi form, ChoiceChip, tema Material 3, unit dan widget test | `lib/screens/halaman_login.dart`, `lib/screens/halaman_kebiasaan.dart`, `test/` | Login, Registrasi, Kebiasaan |
| Job 8: Navigasi multi-halaman | Named route, Drawer, pengiriman arguments, `Navigator.pop` | `lib/main.dart`, `lib/widgets/sehatku_drawer.dart` | Seluruh halaman |
| Job 9: State management | `ChangeNotifier`, `MultiProvider`, provider lintas halaman | `lib/providers/` | Beranda, Kebiasaan, Wellness, Evaluasi |
| Job 10: Penyimpanan lokal | SharedPreferences dan SQLite dengan migration database | `lib/services/`, `lib/database/database_helper.dart` | Profil, Kebiasaan, Wellness, Evaluasi |
| Job 12: Autentikasi dan Firebase | Registrasi, login, logout, profil, sinkronisasi Firestore per UID | `lib/services/auth_service.dart`, `lib/services/profile_service.dart`, `lib/services/firestore_sync_service.dart` | Login, Profil, seluruh modul data |
| Integrasi REST API | Endpoint HTTPS, model JSON, loading, error, timeout, retry | `lib/config/api_config.dart`, `lib/services/nutrition_service.dart` | Cek Gizi Makanan |

## Struktur Folder Penting

```text
lib/
├── config/
├── database/
├── models/
├── providers/
├── repositories/
├── screens/
├── services/
├── utils/
├── widgets/
└── main.dart

assets/
├── data/
└── images/

test/
```

## Pengujian

Skenario yang diuji meliputi:

- Durasi tidur yang melewati tengah malam.
- Validasi progres kebiasaan.
- Isolasi data kebiasaan antarakun.
- Reset progres kebiasaan pada tanggal berbeda.
- Pencarian dan parsing nilai gizi.
- Validasi form login.
- Serialisasi mood dan catatan mood.

Perintah pengujian:

```shell
flutter analyze
flutter test
flutter build apk --debug
```

## Persiapan ZIP Pengumpulan

Sebelum membuat ZIP:

```shell
flutter clean
flutter pub get
flutter analyze
flutter test
```

Jangan memasukkan folder berikut ke ZIP:

```text
build/
.dart_tool/
```

Struktur pengumpulan yang disarankan:

```text
TIN6145_ProyekAkhir_Kelompok2_SehatKuHarian/
├── android/
├── assets/
├── lib/
├── screenshots/
├── test/
├── README.md
├── pubspec.yaml
├── pubspec.lock
└── firebase_options.dart
```

Folder `screenshots/` perlu diisi dengan tangkapan layar halaman utama
aplikasi, seperti onboarding, login, registrasi, beranda, gizi, olahraga,
tidur dan mood, kebiasaan tambahan, evaluasi, profil, dan pengaturan.

## Sumber Luar

- Flutter: https://docs.flutter.dev/
- FlutterFire: https://firebase.google.com/docs/flutter/setup
- Firebase Authentication:
  https://firebase.google.com/docs/auth/flutter/start
- Cloud Firestore:
  https://firebase.google.com/docs/firestore
- Open Food Facts API: https://world.openfoodfacts.org/data
- Provider: https://pub.dev/packages/provider
- SharedPreferences: https://pub.dev/packages/shared_preferences
- sqflite: https://pub.dev/packages/sqflite
- http: https://pub.dev/packages/http
