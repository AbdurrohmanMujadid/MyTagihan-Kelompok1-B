# Aplikasi mobile Flutter offline-first untuk mencatat, mengelola, dan mengingatkan tagihan rutin dengan GetX, SQLite, Firebase Auth, Cloud Firestore, dan notifikasi lokal.

# MyTagihan

Aplikasi mobile berbasis Flutter untuk mencatat, memantau, dan mengingatkan tagihan rutin secara **offline-first**. Data tagihan disimpan terlebih dahulu di SQLite lokal agar tetap responsif tanpa koneksi internet, lalu disinkronkan ke Cloud Firestore per akun pengguna.

## Fitur Utama

- **Autentikasi Akun (Firebase Auth):** Registrasi, login, logout, sesi otomatis pada splash screen, serta kirim tautan reset password lewat email.
- **Offline-First Storage:** Setiap perubahan dibaca dan ditulis ke SQLite lokal (`mytagihan.db`) terlebih dahulu, lalu disinkronkan ke Cloud Firestore (`users/{uid}/bills/{billId}`) dengan penanganan timeout dan banner status koneksi.
- **Isolasi Data per Akun:** Query cache lokal selalu difilter berdasarkan `userId` dan pengingat dibersihkan saat logout agar data antar akun tidak tercampur.
- **Dashboard & Manajemen Tagihan (CRUD):**
  - Kartu ringkasan total tagihan belum lunas, progress bar pelunasan, jumlah tagihan terlambat, dan total terbayar bulan ini.
  - Tambah, edit, tandai lunas/belum lunas, dan hapus tagihan (lengkap dengan preview format Rupiah otomatis dan konfirmasi aksi).
  - Filter kombinasi berdasarkan status (**Semua**, **Belum Lunas**, **Lunas**) dan kategori (**Kos/Hunian**, **Utilitas**, **Internet**, **Langganan**, dan lainnya).
  - Tarik layar ke bawah (*pull-to-refresh*) atau ketuk ikon sinkronisasi untuk memperbarui data dari cloud.
- **Riwayat Pembayaran:** Pengelompokan tagihan lunas per bulan terbaru beserta total nominal terbayar dan filter kategori mandiri.
- **Pengingat Notifikasi Lokal:** Penjadwalan notifikasi otomatis pukul **09:00** waktu lokal (deteksi WIB/WITA/WIT/UTC) untuk pilihan **Hari-H**, **H-1**, dan **H-3**, dengan *fallback* otomatis ke mode *inexact* apabila izin *exact alarm* belum aktif di Android 14+.
- **Navigasi & Halaman Profil:** Bottom Navigation Bar dengan tiga tab (**Tagihan**, **Riwayat**, **Profil**). Halaman profil menyediakan informasi akun, salin UID, ringkasan statistik tagihan, sinkronisasi cloud, dialog **Tes Notifikasi** (langsung & tunda 5 detik), reset password, dan keluar akun.

## Tech Stack

- **Framework & Bahasa:** Flutter (Material 3), Dart
- **State Management & Routing:** GetX
- **Backend & Autentikasi:** Firebase Authentication & Cloud Firestore
- **Penyimpanan Lokal:** SQLite (`sqflite`)
- **Notifikasi:** `flutter_local_notifications` & `timezone`

## Struktur Proyek (`lib/`)

```text
lib/
├── controllers/
│   ├── auth_controller.dart        # State autentikasi pengguna
│   └── bill_controller.dart        # Logika CRUD offline-first, filter, sync, dan notifikasi
├── models/
│   └── bill_model.dart             # Model tagihan serta mapping SQLite & Firestore
├── routes/
│   └── app_routes.dart             # Konstanta rute navigasi GetX
├── services/
│   ├── auth_service.dart           # Integrasi Firebase Authentication
│   ├── firestore_service.dart      # CRUD & batch sync Cloud Firestore
│   ├── local_db_service.dart       # Pengelolaan database SQLite lokal
│   └── notification_service.dart   # Inisialisasi, izin, penjadwalan & tes notifikasi lokal
├── views/
│   ├── splash_view.dart            # Layar awal & pengecekan sesi
│   ├── auth_view.dart              # Halaman login & registrasi
│   ├── main_view.dart              # Shell Bottom Navigation Bar & tab Tagihan
│   ├── history_view.dart           # Tab Riwayat pembayaran per bulan
│   ├── profile_view.dart           # Tab Profil, sinkronisasi, tes notifikasi & reset password
│   ├── bill_form_view.dart         # Form tambah & edit tagihan
│   └── bill_detail_view.dart       # Detail tagihan, ubah status lunas, edit & hapus
├── firebase_options.dart           # Konfigurasi FlutterFire
└── main.dart                       # Entry point, inisialisasi Firebase/notifikasi, tema & rute
```

## Aturan Keamanan Cloud Firestore

Pastikan Firestore Rules di Firebase Console mengizinkan akses hanya kepada pemilik akun yang sedang login:

```text
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId}/bills/{billId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

## Cara Menjalankan Proyek

### Prasyarat
- Flutter SDK & Dart terpasang
- Android Studio / emulator atau perangkat Android fisik (`minSdk = 24`, `compileSdk = 36`)
- Proyek Firebase dengan **Email/Password Authentication** dan **Cloud Firestore** aktif

### Langkah Instalasi
1. Clone repositori ini lalu masuk ke folder proyek `mytagihan`.
2. Unduh dependensi:
   ```bash
   flutter pub get
   ```
3. Pastikan file konfigurasi Firebase (`android/app/google-services.json` dan `lib/firebase_options.dart`) sudah terhubung ke proyek Firebase milikmu (bisa dibuat ulang menggunakan `flutterfire configure`).
4. Jalankan aplikasi di emulator atau perangkat Android:
   ```bash
   flutter run
   ```
5. Saat pertama kali masuk ke halaman utama, izinkan notifikasi Android. Pengingat dapat langsung diuji melalui tab **Profil → Tes notifikasi**.

## Pengembang

- **Abdurrohman Mujadid**
- Jurusan Informatika, Fakultas Teknik — Universitas Sultan Ageng Tirtayasa (Untirta)
- Proyek Mata Kuliah **Pemrograman Sistem Mobile** (Semester 5)
