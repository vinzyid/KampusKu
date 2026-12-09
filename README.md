# KampusKu: Jadwal dan Tugas Kuliah

Proyek Akhir Pengembangan Aplikasi Mobile (TIN6145), Kelas TI-5J, Kelompok 4.

KampusKu membantu mahasiswa mengatur jadwal kuliah per hari, mencatat tugas beserta tenggat dan status selesai, dan melihat tenggat terdekat di Beranda. Data hari libur nasional diambil dari REST API publik. Asisten belajar berbasis AI membaca jadwal, tugas, dan hari libur untuk menyusun rencana belajar dan memecah tugas besar menjadi langkah kecil.

## Anggota

| Nama | NIM | Peran |
|---|---|---|
| Rafi Pandya Prabowo | 24051130076 | Firebase (Auth dan Firestore), backend Laravel, integrasi API, asisten AI, penyimpanan lokal, implicit intent, pengujian |
| Rama Putra Mahendra | 24051130042 | Antarmuka Flutter: Beranda, Jadwal, Tugas, widget pakai ulang, navigasi dan Drawer |
| Dhiyan Sigit Dzaqita | 24051130074 | Menyusun dan merapikan laporan, mengusulkan ide desain tampilan |

## Fitur

- Registrasi, login, logout, dan lupa kata sandi dengan Firebase Authentication (email dan kata sandi)
- Profil mahasiswa (nama, NIM, prodi, semester) di Cloud Firestore
- Jadwal kuliah per hari: tambah, lihat, ubah, hapus mata kuliah
- Tugas: tambah, lihat, ubah, hapus, tandai selesai, cari, filter, geser untuk hapus dengan tombol urungkan
- Pengingat tenggat terdekat di Beranda, rentang hari diatur di Pengaturan
- Hari libur nasional per tahun dari REST API, tersimpan lokal untuk dibuka tanpa internet
- Asisten belajar: tanya jawab soal jadwal dan tugas, serta usulan langkah kerja per tugas
- Tema terang dan gelap, alamat server asisten bisa diganti dari Pengaturan
- Implicit intent: bagikan tugas ke aplikasi lain, terima teks yang dibagikan ke KampusKu sebagai tugas baru, buka hari libur di browser, dan lihat lokasi kampus di aplikasi peta

## Arsitektur

```
Flutter (Android)
 ├─ Firebase Authentication ─ daftar, masuk, keluar, lupa kata sandi
 ├─ Cloud Firestore ───────── profil, jadwal, tugas (users/{uid}/...)
 ├─ SQLite (sqflite) ──────── cache jadwal, tugas, hari libur
 ├─ SharedPreferences ─────── pengaturan, profil terakhir
 ├─ dayoffapi.vercel.app ──── REST API hari libur (HTTPS, tanpa kunci)
 └─ Backend Laravel 13 (hanya untuk asisten AI)
        ├─ cek ID token Firebase di setiap permintaan
        ├─ PostgreSQL di Supabase ─ holidays, assistant_logs
        └─ GripHub Router ──────── model bahasa untuk asisten belajar
```

Firebase dipakai sebagai BaaS (Backend as a Service) di public cloud: login dan data utama tidak butuh server sendiri. Laravel hanya dipakai untuk asisten AI karena kunci GripHub tidak boleh ada di aplikasi. Aplikasi mengirim ID token Firebase, lalu server memeriksa tanda tangan token itu dengan kunci publik Google sebelum memanggil model.

## Asisten belajar (AI)

Asisten dipakai untuk dua hal:

1. **Tanya jawab** (`POST /api/assistant/chat`). Aplikasi mengirim pertanyaan beserta jadwal kuliah dan tugas yang belum selesai. Server menambahkan hari libur nasional 60 hari ke depan dari tabel `holidays`, lalu meneruskannya ke model. Contoh pertanyaan: tugas mana yang dikerjakan dulu, rencana belajar 7 hari, hari paling longgar minggu ini.
2. **Pecah tugas** (`POST /api/assistant/breakdown`). Di Detail tugas, tombol "Susun dengan asisten" meminta 3 sampai 7 langkah kerja beserta perkiraan menit. Langkah bisa dicentang dan disimpan bersama tugas (kolom `steps`).

Alur dan pengaman:

- Aplikasi tidak pernah memegang kunci AI. Permintaan lewat backend dengan ID token Firebase, dibatasi 20 permintaan per menit.
- Server memanggil GripHub Router (`https://griphubrouter.web.id/v1/chat/completions`, format OpenAI) dengan model `deepseek-v4.1-flash`. Bila model itu gagal, server otomatis mencoba `gemini-4-hydrogen`.
- Jawaban dirapikan sebelum dikirim: tanpa emoji, tanpa Markdown, dan tanpa tanda pisah panjang. Balasan JSON untuk pecah tugas diambil walau model membungkusnya dengan teks.
- Kegagalan diubah menjadi pesan singkat untuk pengguna: kunci kosong atau ditolak (503), kuota habis (429), layanan bermasalah (502), atau server AI tidak terjangkau (504).
- Setiap permintaan dicatat di tabel `assistant_logs` (uid Firebase, jenis, model, status, jumlah token masuk dan keluar) untuk memantau pemakaian.
- Di layar Asisten ada catatan bahwa jawaban dibuat oleh AI dan perlu diperiksa lagi.

## Cara menjalankan

### Kebutuhan

- Flutter stabil 3.47 (Dart 3.13) dan Android SDK, emulator atau HP Android
- Backend asisten (opsional): PHP 8.4 dengan ekstensi `pdo_pgsql`, Composer 2

### 1. Aplikasi Flutter

```bash
flutter pub get
flutter run
```

Konfigurasi klien Firebase sudah ada di `lib/firebase_options.dart` (proyek `prak12mobile`), jadi aplikasi langsung bisa daftar, masuk, dan menyimpan data tanpa langkah tambahan. Aturan keamanan Firestore ada di `firestore.rules` dan dipasang dengan `firebase deploy --only firestore:rules`.

### 2. Backend Laravel (untuk asisten AI)

```bash
cd backend
composer install
cp .env.example .env
php artisan key:generate
# isi DB_PASSWORD (Supabase) dan GRIPHUB_API_KEY di .env
# FIREBASE_PROJECT_ID sudah terisi prak12mobile
php artisan migrate
php artisan serve --host=0.0.0.0 --port=8000
```

Untuk mencoba tanpa Supabase, ganti `DB_CONNECTION=sqlite` di `.env` lalu jalankan `php artisan migrate`.

- Emulator Android memakai alamat server asisten bawaan `http://10.0.2.2:8000`.
- HP fisik: buka Pengaturan > Alamat server asisten AI, isi `http://<IP laptop>:8000`. HP dan laptop harus satu jaringan.
- Host `db.<project-ref>.supabase.co` hanya bisa diakses lewat IPv6. Jika jaringan hanya IPv4, pakai alamat Session pooler dari dasbor Supabase (Connect > Session pooler) untuk `DB_HOST`, `DB_PORT`, dan `DB_USERNAME`.
- Uji backend: `php artisan test`.

Jadwal, tugas, dan hari libur yang sudah pernah dimuat tetap bisa dibuka tanpa koneksi dari cache SQLite. Asisten butuh server Laravel; fitur lain hanya butuh internet untuk Firebase.

## Akun uji

| Email | Kata sandi |
|---|---|
| demo@kampusku.test | kampusku123 |

Akun uji sudah terdaftar di Firebase Authentication proyek `prak12mobile` dan berisi contoh 7 mata kuliah dan 6 tugas. Akun baru juga bisa dibuat langsung dari halaman Daftar.

## Konfigurasi API

Semua alamat dan batas waktu ada di satu berkas: `lib/config/api_config.dart`.

| Kunci | Nilai | Keterangan |
|---|---|---|
| `holidayApiUrl` | `https://dayoffapi.vercel.app/api` | REST API hari libur, HTTPS, tanpa kunci |
| `defaultBackendUrl` | `http://10.0.2.2:8000` | Server asisten (Laravel), bisa diganti di Pengaturan |
| `requestTimeout` | 15 detik | Batas waktu REST API |
| `assistantTimeout` | 90 detik | Batas waktu asisten |

Kunci rahasia disimpan di `backend/.env` (tidak ikut dikumpulkan): `DB_PASSWORD`, `GRIPHUB_API_KEY` (kunci dari https://griphubrouter.web.id). Konfigurasi klien Firebase di `lib/firebase_options.dart` boleh ikut karena bukan rahasia; akses data dijaga oleh login dan `firestore.rules`. Asisten memakai model `deepseek-v4.1-flash` (`GRIPHUB_MODEL`) dan otomatis mencoba `gemini-4-hydrogen` (`GRIPHUB_FALLBACK_MODEL`) bila model pertama gagal. Contoh isinya ada di `backend/.env.example`. Build rilis Android hanya mengizinkan HTTPS; HTTP ke server lokal hanya diizinkan di build debug (`android/app/src/debug/AndroidManifest.xml`).

Contoh balasan API hari libur:

```json
[{ "tanggal": "2026-01-1", "keterangan": "Tahun Baru 2026 Masehi", "is_cuti": false }]
```

Endpoint backend:

| Metode | Path | Keterangan |
|---|---|---|
| GET | `/api/holidays?year=2026` | Hari libur dari PostgreSQL, disinkron dari API publik |
| POST | `/api/assistant/chat` | Tanya jawab asisten |
| POST | `/api/assistant/breakdown` | Usulan langkah kerja untuk satu tugas |

Endpoint asisten butuh header `Authorization: Bearer <ID token Firebase>`. Token diperiksa oleh `app/Http/Middleware/VerifyFirebaseToken.php`.

## Struktur koleksi Cloud Firestore

```
users/{uid}                 name, email, nim, studyProgram, semester, updatedAt
users/{uid}/courses/{id}    name, lecturer, room, day (1-7), startTime, endTime, credits, colorIndex
users/{uid}/tasks/{id}      title, deadline (Timestamp), courseId, courseName, note, priority,
                            isDone, steps [{title, minutes, done}], createdAt, updatedAt
```

`firestore.rules` hanya mengizinkan pengguna yang sudah masuk membaca dan menulis dokumen di bawah `users/{uid}` miliknya sendiri.

Tabel di PostgreSQL Supabase (dipakai server asisten):

```
holidays        id, date, name, is_collective_leave, year
assistant_logs  id, firebase_uid, kind, model, input_tokens, output_tokens, status
```

## Struktur folder

```
lib/
  config/       api_config.dart (alamat API dan batas waktu)
  core/theme/   warna, jarak, ThemeData
  core/utils/   date_helper.dart, validators.dart
  models/       Course, Task, TaskStep, Holiday, UserProfile, ChatMessage
  services/     auth (Firebase Auth), firestore, local_db (sqflite), settings (prefs), holiday (http), api_client dan assistant, intent (share dan url_launcher)
  providers/    ChangeNotifier untuk auth, jadwal, tugas, pengaturan, asisten
  widgets/      widget yang dipakai ulang
  screens/      halaman per fitur
  routes.dart   named route
  firebase_options.dart  konfigurasi klien Firebase
  main.dart     inisialisasi Firebase, layanan, dan Provider
firestore.rules aturan keamanan Firestore
backend/        Laravel 13 (hari libur dan asisten AI)
screenshots/    tangkapan layar
```

## Pemetaan modul ke file dan layar

| Modul | Bukti di kode | Layar |
|---|---|---|
| Job 1 Pengenalan Flutter | Struktur `lib/` di atas, README ini | Semua |
| Job 2 Dasar Dart | Null safety di semua model, `List`/`Map` di `ScheduleProvider.byDay`, fungsi bantu di `core/utils/date_helper.dart` dan `validators.dart` | Jadwal, Tugas |
| Job 3 OOP dan async | Class model dengan constructor, `fromJson`/`fromMap`/`toMap` di `models/`; `async`/`await` dan `try-catch` di `services/` dan `providers/` | Semua |
| Job 4 Widget | `MaterialApp` di `main.dart`; `Scaffold` dan `AppBar` di tiap halaman; Stateless (`TaskTile`, `CourseTile`) dan Stateful (`LoginScreen`, `TasksTab`); `Image.asset` di `widgets/brand_mark.dart`; tombol di semua form | Masuk, Beranda |
| Job 5 Layout dasar | `screens/home/dashboard_tab.dart`: `Row`, `Column`, `Container`, `Padding`, `Stack` (avatar dan lencana semester), `Expanded` (ringkasan) | Beranda |
| Job 6 Layout responsif | `ListView.separated` di Jadwal dan Tugas; widget pakai ulang di `widgets/` (`AppCard`, `TaskTile`, `CourseTile`, `EmptyState`, `AppTextField`, `SectionHeader`); `SafeArea` dan `MediaQuery` di `login_screen.dart` dan `assistant_screen.dart` | Jadwal, Tugas, Asisten |
| Job 7 Implicit Intents | `services/intent_service.dart`: `ACTION_SEND` dengan chooser lewat `share_plus` (tombol Bagikan di detail tugas), `ACTION_VIEW` dengan URI https (ketuk hari libur) dan URI `geo:` (tombol peta di form mata kuliah) lewat `url_launcher`; `<queries>` dan intent filter `SEND text/plain` di `AndroidManifest.xml`; `MainActivity.kt` meneruskan teks masuk ke Flutter lewat `MethodChannel`, lalu `home_shell.dart` membuka form tugas baru | Detail tugas, Libur, Form mata kuliah |
| Job 8 Navigasi | Named route di `routes.dart`; kirim data lewat `arguments` (`TaskFormArgs`, `Course`, id tugas); kembalikan data lewat `Navigator.pop(context, hasil)` di form dan detail; `Drawer` di `widgets/app_drawer.dart`; `NavigationBar` di `home_shell.dart` | Semua |
| Job 9 State management | `ChangeNotifier` di `providers/`, `MultiProvider` dan `ChangeNotifierProxyProvider` di `main.dart` | Beranda, Jadwal, Tugas, Profil |
| Job 10 Penyimpanan lokal | `SharedPreferences` di `services/settings_service.dart`; SQLite di `services/local_db_service.dart` (tabel courses, tasks, holidays) | Pengaturan, Jadwal, Tugas, Libur |
| Job 11 REST API dan JSON | Package `http`, `Holiday.fromJson`, `FutureBuilder` dengan status loading, kosong, dan error di `services/holiday_service.dart` dan `screens/holidays/holidays_tab.dart` | Libur |
| Job 12 Autentikasi dan Firebase | Firebase Authentication di `services/auth_service.dart` dan `providers/auth_provider.dart` (daftar, masuk, keluar, lupa kata sandi); Cloud Firestore di `services/firestore_service.dart` (profil, CRUD jadwal dan tugas); `Firebase.initializeApp` di `main.dart`; aturan di `firestore.rules` | Masuk, Daftar, Profil, Jadwal, Tugas |
| REST API | `http` + `Holiday.fromJson` + `FutureBuilder` + loading/error + `timeout` + HTTPS di `holiday_service.dart` dan `holidays_tab.dart`; alamat di `config/api_config.dart` | Libur, Beranda |

## Pengujian

- `flutter test`: model (termasuk baca dan tulis format Firestore), helper tanggal, validator, teks bagikan ke form tugas (11 tes)
- `cd backend && php artisan test`: sinkron hari libur, fallback saat API mati, penolakan tanpa token Firebase, asisten GripHub termasuk model cadangan (9 tes)
- Uji manual di emulator: daftar akun baru, masuk, keluar, tambah dan ubah tugas, asisten membalas dengan data dari Firestore

## Sumber luar

- Paket Flutter dari pub.dev: provider, shared_preferences, sqflite, path, http, firebase_core, firebase_auth, cloud_firestore, intl, google_fonts, url_launcher, share_plus
- Firebase Authentication dan Cloud Firestore: https://firebase.google.com/docs/flutter/setup
- Verifikasi ID token Firebase di server dengan firebase/php-jwt: https://firebase.google.com/docs/auth/admin/verify-id-tokens
- Laravel 13: https://laravel.com/docs
- API hari libur: https://dayoffapi.vercel.app
- Asisten AI memakai GripHub Router (https://griphubrouter.web.id, gateway kompatibel OpenAI `/v1/chat/completions`) dengan model deepseek-v4.1-flash dan gemini-4-hydrogen
- Pedoman desain mengacu pada skill "unslop" oleh Damir Sokolovsky (CC BY 4.0): https://github.com/heydamir/unslop
- Font Figtree (SIL Open Font License) dari Google Fonts: https://fonts.google.com/specimen/Figtree
- Supabase (PostgreSQL terkelola): https://supabase.com/docs
- Dokumentasi resmi Flutter: https://docs.flutter.dev
