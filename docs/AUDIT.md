# Audit Frontend Mobile — Kayutangan Heritage

Tanggal audit: 27 November 2026 · Flutter 3.47.1 / Dart 3.13.1

## Kondisi awal

- **Struktur**: per fitur (`account`, `auth`, `category`, `home`, `map`, `ticket`) dengan lapisan `domain / data / presentation`; state management `ChangeNotifier` + `ListenableBuilder` (tanpa package state management).
- **Halaman**: Welcome, Login, Register, Home (4 tab), Kategori, Detail Tempat, Peta Wisata, Beli Tiket, Ringkasan Pesanan, Pembayaran, Pembayaran Berhasil, Tiket Saya, Detail Tiket, Akun, Informasi Akun, Edit Akun, Pengaturan.
- **Baseline**: `flutter analyze` 89 issue (7 warning `unused_import`, sisanya info/deprecated); 12 test lulus.

## Temuan utama

| Area | Temuan |
|---|---|
| Arsitektur | 7 ViewModel diteruskan manual lewat konstruktor setiap halaman; tidak ada DI / router terpusat |
| Arsitektur | Semua repository **sinkron** → tidak siap REST API |
| Arsitektur | `MapViewModel` memanggil HTTP langsung; `AuthViewModel` meng-import `http` tanpa dipakai |
| Kode mati | `auth/presentation/pages/*` (login palsu yang selalu sukses), `lib/core/api_config.dart`, `auth_remote_datasource.dart` dengan `print()` |
| Bug | `getPlacesByCategory` mengabaikan kategori (selalu 3 tempat pertama) |
| Bug | Tab Akun & Peta punya tombol back yang mem-`pop` HomePage (layar hitam / keluar) |
| Bug | Detail tiket: label Tanggal & Waktu tertukar |
| Bug | Logout tidak menghapus sesi; profil selalu data dummy "Budi" |
| Bug | `BuatPesanan` diam-diam mengisi data dummy ("Budi Galaksi", "9 September 2026") bila form kosong |
| Bug | Harga Turis 10.000 di app vs 15.000 di backend |
| Bug | Ganti bahasa tidak me-rebuild halaman di bawah stack |
| Platform | `AndroidManifest` tidak mendeklarasikan izin lokasi (GPS selalu jatuh ke simulasi) & `INTERNET` di build release |
| Platform | iOS `Info.plist` tanpa deskripsi izin lokasi/kamera |
| UX | Tidak ada loading/empty/error state konsisten, tidak ada validasi form, tombol "Buka Rute Lokasi" & "Lihat Lokasi" tidak berfungsi |
| Duplikasi | Watermark pattern (±12x), header kartu tiket, tile kategori, format rupiah & nama bulan |
| Performa | `Image.network` tanpa `cacheWidth`/placeholder, `setState` seluruh halaman per carousel swipe, file 500–800 baris |
| Keamanan | Password disimpan di entitas `User` di memori; `print()` respons API; dependency `gemini_ai` tidak dipakai |

## Prioritas perbaikan (yang dikerjakan)

1. **P0** — Fondasi: DI container, router + guard, repository async, API client, secure storage, base ViewModel.
2. **P0** — Bug fungsional & izin platform (manifest/Info.plist).
3. **P1** — UI/UX: komponen reusable, state loading/empty/error, validasi form, dialog konfirmasi.
4. **P1** — Fitur perangkat: GPS, kamera admin, FCM, Google Maps (dengan fallback OSM).
5. **P2** — Dokumentasi integrasi backend & konfigurasi eksternal.
