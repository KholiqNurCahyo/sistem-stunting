# SiTumbuh Mobile (Flutter)

Aplikasi mobile Android/Web untuk sistem pemantauan tumbuh kembang balita dan deteksi dini stunting **SiTumbuh Posyandu**.

## Fitur Utama
- **Layar Login Awal + Lanjutkan Tanpa Login:** Petugas/Admin dapat masuk dengan kredensial yang tersimpan otomatis selama **2 bulan (60 hari)**, sementara Orang Tua/Warga dapat memilih **Lanjutkan Tanpa Login** (akses read-only).
- **Cek Anak + Filter:** Pencarian balita berdasarkan nama/NIK serta filter **Jenis Kelamin** (`L`/`P`) dan **Kelompok Usia** (`0–11 bln`, `12–23 bln`, `24–60 bln`, `> 60 bln`).
- **Cek Mandiri (Kalkulator):** Perhitungan cepat Skor Z dan penjelasan zona warna aman berbasis standar Kemenkes RI 2020 / WHO.
- **Mode Kader & Admin (CRUD Lengkap):** Kelola data balita, catat/edit/hapus pemeriksaan Posyandu, serta manajemen akun pengguna (khusus Admin).

## Koneksi Backend
Terhubung ke database **TiDB Cloud** yang sama dengan web melalui endpoint JSON PHP di Vercel:
- `https://sistem-stunting.vercel.app/api_mobile.php`

## Menjalankan Proyek
```bash
flutter pub get
flutter run -d chrome   # atau pilih perangkat Android / Emulator
flutter build apk --release
```
