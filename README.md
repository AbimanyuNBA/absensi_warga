<div align="center">

# 🏘️ Pendaftaran Warga

### Aplikasi pendataan warga dengan **QR Code** dan **absensi wajah berbasis AI**

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Supabase](https://img.shields.io/badge/Supabase-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white)
![TensorFlow Lite](https://img.shields.io/badge/TensorFlow%20Lite-FF6F00?style=for-the-badge&logo=tensorflow&logoColor=white)
![Google ML Kit](https://img.shields.io/badge/ML%20Kit-4285F4?style=for-the-badge&logo=google&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)

*Daftarkan warga, buat QR Code identitas, lalu verifikasi kehadiran cukup dengan wajah.*

</div>

---

## 📑 Daftar Isi

- [Tentang Proyek](#-tentang-proyek)
- [Fitur Utama](#-fitur-utama)
- [Cara Kerja Pengenalan Wajah](#-cara-kerja-pengenalan-wajah)
- [Teknologi](#-teknologi)
- [Struktur Proyek](#-struktur-proyek)
- [Instalasi](#-instalasi)
- [Konfigurasi Supabase](#-konfigurasi-supabase)
- [Menjalankan Aplikasi](#-menjalankan-aplikasi)
- [Mengatur Ambang Kemiripan](#-mengatur-ambang-kemiripan)
- [Troubleshooting](#-troubleshooting)
- [Catatan Keamanan](#-catatan-keamanan)
- [Pengembangan Selanjutnya](#-pengembangan-selanjutnya)

---

## 📖 Tentang Proyek

**Pendaftaran Warga** adalah aplikasi mobile (Flutter) untuk mengelola data warga di suatu wilayah. Selain operasi CRUD biasa, aplikasi ini dilengkapi:

1. **QR Code identitas** untuk setiap warga, yang bisa dipindai untuk menampilkan data dengan cepat.
2. **Absensi / verifikasi wajah** memakai model **MobileFaceNet** (TensorFlow Lite) yang berjalan langsung di perangkat, sehingga proses pengenalan tidak membutuhkan server khusus.

Data warga, foto, dan log absensi disimpan di **Supabase** (PostgreSQL + Storage).

---

## ✨ Fitur Utama

| Fitur | Deskripsi |
|---|---|
| 👥 **Data Warga (CRUD)** | Tambah, lihat, ubah, dan hapus data warga: nama, alamat, nomor telepon, lokasi, dan foto. |
| 🖼️ **Upload Foto** | Foto warga diunggah ke Supabase Storage (bucket `foto_warga`). Foto lama otomatis dihapus saat diganti. |
| 📍 **Relasi Lokasi** | Setiap warga terhubung ke satu lokasi (Pangkalpinang, Sungailiat, Koba, Toboali). |
| 🔳 **QR Code Warga** | Generate QR Code berisi ID warga untuk tiap data. |
| 📷 **Scan QR** | Pindai QR untuk menampilkan kartu data warga, dilengkapi tombol senter. |
| 🧠 **Registrasi Wajah** | Ekstrak *face embedding* (192 dimensi) dari foto warga lalu simpan ke database. |
| ✅ **Absensi Wajah** | Ambil foto lewat kamera depan, cocokkan dengan semua wajah terdaftar, dan catat hasilnya ke `log_absensi`. |
| 📊 **Skor Kemiripan** | Hasil verifikasi menampilkan persentase kemiripan (cosine similarity). |

---

## 🧬 Cara Kerja Pengenalan Wajah

```mermaid
flowchart LR
    subgraph REG["🧠 Registrasi Wajah"]
        A[Foto warga di Storage] --> B[Deteksi wajah<br/>ML Kit]
        B --> C[Crop + resize<br/>112 x 112]
        C --> D[MobileFaceNet<br/>TFLite]
        D --> E[(Embedding 192 angka<br/>tabel warga)]
    end

    subgraph ABS["✅ Absensi Wajah"]
        F[Foto dari kamera depan] --> G[Deteksi + crop wajah]
        G --> H[MobileFaceNet<br/>TFLite]
        H --> I{Cosine similarity<br/>dengan semua embedding}
        E -.-> I
        I -->|skor ≥ ambang| J[✔ Dikenali<br/>catat ke log_absensi]
        I -->|skor < ambang| K[✘ Tidak dikenali]
    end
```

**Langkah singkat:**

1. **Deteksi**: Google ML Kit mencari wajah terbesar pada foto.
2. **Praproses**: area wajah di-crop, diubah ke 112×112 piksel, dan dinormalisasi ke rentang `[-1, 1]`.
3. **Embedding**: model `mobilefacenet.tflite` mengubah wajah menjadi vektor 192 angka.
4. **Pencocokan**: vektor baru dibandingkan dengan semua embedding tersimpan memakai *cosine similarity*. Skor tertinggi yang melewati ambang dianggap cocok.

---

## 🛠️ Teknologi

| Kategori | Teknologi |
|---|---|
| Framework | Flutter (Dart `^3.14.0`) |
| Backend / Database | Supabase (`supabase_flutter`) |
| Deteksi wajah | `google_mlkit_face_detection` |
| Inferensi AI | `tflite_flutter` + model MobileFaceNet |
| Kamera | `camera`, `image_picker` |
| QR Code | `qr_flutter` (generate), `mobile_scanner` (scan) |
| Pengolahan gambar | `image` |
| Jaringan & file | `http`, `path_provider`, `cached_network_image` |

---

## 📂 Struktur Proyek

```
pendaftaran_warga/
├── assets/
│   └── models/
│       └── mobilefacenet.tflite      # Model pengenalan wajah (±5 MB)
├── lib/
│   ├── main.dart                     # Entry point + inisialisasi Supabase
│   ├── models/
│   │   ├── warga.dart                # Model data warga (+ helper QR)
│   │   └── lokasi.dart               # Model data lokasi
│   ├── services/
│   │   ├── warga_service.dart        # CRUD, storage, embedding, log absensi
│   │   └── face_service.dart         # Deteksi wajah, embedding, kemiripan
│   └── screens/
│       ├── list_warga_screen.dart    # Beranda: daftar warga
│       ├── form_warga_screen.dart    # Tambah / edit warga
│       ├── qr_code_screen.dart       # Tampilan QR Code warga
│       ├── scan_qr_screen.dart       # Pemindai QR
│       ├── registrasi_warga_screen.dart  # Registrasi wajah
│       └── absensi_warga_screen.dart     # Absensi / verifikasi wajah
├── android/                          # Konfigurasi Android
└── pubspec.yaml
```

---

## 🚀 Instalasi

### Prasyarat

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable) dan Android SDK
- Akun [Supabase](https://supabase.com) (gratis)
- Perangkat Android (disarankan HP asli, karena fitur kamera dan wajah paling akurat diuji di perangkat fisik)
- Ruang penyimpanan kosong di HP minimal ±500 MB untuk instalasi APK debug

### Langkah

```bash
# 1. Clone repository
git clone https://github.com/AbimanyuNBA/pendaftaran_warga.git
cd pendaftaran_warga

# 2. Unduh dependensi
flutter pub get
```

Pastikan file model sudah ada di `assets/models/mobilefacenet.tflite` dan terdaftar di `pubspec.yaml`:

```yaml
flutter:
  uses-material-design: true
  assets:
    - assets/models/        # tanda "/" di akhir wajib untuk mendaftarkan folder
```

---

## 🗄️ Konfigurasi Supabase

### 1. Buat proyek dan isi kredensial

Buat proyek baru di Supabase, lalu salin **Project URL** dan **publishable (anon) key** dari menu *Project Settings → API*. Masukkan ke `lib/main.dart`:

```dart
await Supabase.initialize(
  url: 'https://<project-id>.supabase.co',
  publishableKey: '<publishable-key-anda>',
);
```

### 2. Jalankan skema database

Buka **SQL Editor** di dashboard Supabase, tempel script berikut, lalu jalankan.

> ⚠️ Bagian *reset* di awal menghapus tabel `warga`, `lokasi`, dan `log_absensi` beserta isinya. Hapus tiga baris `drop table` kalau datamu mau dipertahankan.

<details>
<summary><b>📜 Klik untuk melihat script SQL lengkap</b></summary>

```sql
-- 0. Reset (hapus tabel lama beserta policy-nya)
drop table if exists public.log_absensi cascade;
drop table if exists public.warga cascade;
drop table if exists public.lokasi cascade;

-- 1. Tabel lokasi
create table public.lokasi (
  id bigint generated by default as identity primary key,
  nama_lokasi text not null unique
);

insert into public.lokasi (nama_lokasi) values
  ('Pangkalpinang'),
  ('Sungailiat'),
  ('Koba'),
  ('Toboali')
on conflict (nama_lokasi) do nothing;

alter table public.lokasi enable row level security;

create policy "Allow public read lokasi"
on public.lokasi for select to public using (true);

-- 2. Tabel warga (termasuk kolom face recognition)
create table public.warga (
  id uuid primary key default gen_random_uuid(),
  nama text not null,
  alamat text not null,
  nomor_telepon text not null,
  gambar text,
  lokasi_id bigint not null references public.lokasi(id) on delete restrict,
  face_embedding jsonb,
  face_registered_at timestamptz,
  created_at timestamptz not null default now()
);

alter table public.warga enable row level security;

create policy "Allow public select warga"
on public.warga for select to public using (true);

create policy "Allow public insert warga"
on public.warga for insert to public with check (true);

create policy "Allow public update warga"
on public.warga for update to public using (true) with check (true);

create policy "Allow public delete warga"
on public.warga for delete to public using (true);

-- 3. Tabel log_absensi
create table public.log_absensi (
  id uuid primary key default gen_random_uuid(),
  warga_id uuid not null references public.warga(id) on delete cascade,
  similarity_score double precision,
  created_at timestamptz not null default now()
);

alter table public.log_absensi enable row level security;

create policy "anon boleh insert log_absensi"
on public.log_absensi for insert to anon, authenticated with check (true);

create policy "anon boleh select log_absensi"
on public.log_absensi for select to anon, authenticated using (true);

-- 4. GRANT (memperbaiki error 42501: permission denied)
grant usage on schema public to anon, authenticated;
grant select on public.lokasi to anon, authenticated;
grant select, insert, update, delete on public.warga to anon, authenticated;
grant select, insert on public.log_absensi to anon, authenticated;

-- 5. Bucket storage untuk foto warga
insert into storage.buckets (id, name, public)
values ('foto_warga', 'foto_warga', true)
on conflict (id) do nothing;

drop policy if exists "Allow public select foto_warga" on storage.objects;
drop policy if exists "Allow public upload foto_warga" on storage.objects;
drop policy if exists "Allow public update foto_warga" on storage.objects;
drop policy if exists "Allow public delete foto_warga" on storage.objects;

create policy "Allow public select foto_warga"
on storage.objects for select to public
using (bucket_id = 'foto_warga');

create policy "Allow public upload foto_warga"
on storage.objects for insert to public
with check (bucket_id = 'foto_warga');

create policy "Allow public update foto_warga"
on storage.objects for update to public
using (bucket_id = 'foto_warga')
with check (bucket_id = 'foto_warga');

create policy "Allow public delete foto_warga"
on storage.objects for delete to public
using (bucket_id = 'foto_warga');
```

</details>

### 3. Skema tabel

| Tabel | Kolom penting |
|---|---|
| `lokasi` | `id`, `nama_lokasi` |
| `warga` | `id` (uuid), `nama`, `alamat`, `nomor_telepon`, `gambar`, `lokasi_id`, `face_embedding` (jsonb), `face_registered_at`, `created_at` |
| `log_absensi` | `id`, `warga_id`, `similarity_score`, `created_at` |

---

## ▶️ Menjalankan Aplikasi

```bash
# Sambungkan HP Android (aktifkan USB Debugging), lalu:
flutter devices
flutter run
```

### Alur penggunaan

1. **Tambah warga** lewat tombol **＋**, isi data lalu pilih foto wajah yang jelas dan menghadap depan.
2. Ketuk ikon **Registrasi Wajah** 🧠 di app bar, lalu tekan **Proses** pada warga yang akan didaftarkan.
3. Ketuk ikon **Absensi** ✅ untuk membuka kamera, lalu ambil foto untuk verifikasi.
4. Gunakan ikon **QR** untuk membuat atau memindai QR Code warga.

---

## 🎚️ Mengatur Ambang Kemiripan

Ambang lolos verifikasi diatur di `lib/services/face_service.dart`:

```dart
static const double _ambangBatas = 0.75; // cosine similarity
```

| Ambang | Efek |
|---|---|
| `0.5 – 0.6` | Longgar. Mudah lolos, tetapi lebih berisiko salah mengenali orang lain. |
| `0.65 – 0.7` | Seimbang untuk kebanyakan kasus absensi. |
| `≥ 0.75` | Ketat. Aman dari salah kenal, tetapi wajah asli bisa ditolak saat cahaya kurang. |

> 💡 Cara menentukan angka yang pas: catat skor wajah asli dan skor wajah orang lain yang tidak terdaftar di kondisi nyata, lalu pilih ambang di antara keduanya.

---

## 🧯 Troubleshooting

<details>
<summary><b><code>No file or variants found for asset: assets/models</code></b></summary>

Folder asset di `pubspec.yaml` harus diakhiri tanda `/`:

```yaml
assets:
  - assets/models/
```

Pastikan juga file `assets/models/mobilefacenet.tflite` benar-benar ada.
</details>

<details>
<summary><b><code>class file for androidx.concurrent.futures.CallbackToFutureAdapter not found</code></b></summary>

Bug build pada plugin `camera_android_camerax` di Gradle 9.x. Tambahkan dependensi yang hilang di `android/build.gradle.kts`, di dalam blok `subprojects { afterEvaluate { ... } }`:

```kotlin
if (project.name == "camera_android_camerax") {
    project.dependencies.add(
        "implementation",
        "androidx.concurrent:concurrent-futures:1.2.0"
    )
}
```
</details>

<details>
<summary><b><code>INSTALL_FAILED_INSUFFICIENT_STORAGE</code></b></summary>

Penyimpanan HP penuh. Kosongkan minimal ±500 MB, atau hapus versi lama aplikasi:

```bash
adb uninstall com.example.pendaftaran_warga
```
</details>

<details>
<summary><b><code>PostgrestException ... permission denied for table ... (code 42501)</code></b></summary>

Role `anon` belum punya izin pada tabel tersebut. Jalankan bagian `GRANT` dan `CREATE POLICY` pada [script SQL](#-konfigurasi-supabase).
</details>

<details>
<summary><b>Wajah selalu "Tidak dikenali"</b></summary>

- Pastikan warga sudah melalui **Registrasi Wajah**.
- Gunakan foto registrasi yang jelas, terang, dan menghadap depan.
- Turunkan ambang kemiripan secara bertahap (lihat [bagian ambang](#-mengatur-ambang-kemiripan)).
</details>

<details>
<summary><b>Build gagal dengan banyak error di <code>scroll_view.dart</code> atau <code>flutter.bat</code></b></summary>

Kemungkinan file milik **Flutter SDK** ikut terubah karena salah edit. Kembalikan lewat git di folder SDK:

```bash
cd <folder-flutter-sdk>
git checkout -- <path-file-yang-berubah>
```
</details>

---

## 🔐 Catatan Keamanan

- Policy RLS pada script di atas bersifat **terbuka** (`to public ... true`) supaya mudah dipakai untuk tugas dan prototipe. Siapa pun yang memiliki kunci publik dapat membaca dan mengubah data.
- Untuk penggunaan sungguhan, tambahkan **Supabase Auth** (login petugas) dan batasi policy ke role `authenticated`.
- Embedding wajah termasuk **data biometrik** yang sensitif. Pastikan ada persetujuan warga dan kebijakan penyimpanan data yang jelas.
- Untuk build **release**, tambahkan izin internet di `android/app/src/main/AndroidManifest.xml`:

  ```xml
  <uses-permission android:name="android.permission.INTERNET"/>
  ```

---

## 🗺️ Pengembangan Selanjutnya

- [ ] Login petugas dengan Supabase Auth dan policy RLS per role
- [ ] Halaman riwayat absensi dan rekap bulanan
- [ ] Deteksi *liveness* (anti foto palsu)
- [ ] Mode uji yang menampilkan skor kemiripan mentah
- [ ] Ekspor laporan ke PDF / Excel
- [ ] Pencarian dan filter data warga berdasarkan lokasi

---

<div align="center">

Dibuat dengan ❤️ dan Flutter oleh **Abimanyu**
[GitHub](https://github.com/AbimanyuNBA)

</div>
