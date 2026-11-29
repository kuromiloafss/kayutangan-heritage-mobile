# Integrasi Backend (Mode API)

Aplikasi berkomunikasi **hanya** dengan `backend-utama` melalui API Client Layer
(`lib/core/network`). Tidak ada akses langsung ke MySQL maupun Gemini dari aplikasi.
Kontrak lengkap endpoint: `backend-utama/README.md`.

## Menjalankan dalam mode API

```bash
cp env/dev.example.json env/dev.json
# set "USE_MOCK_DATA": false dan "API_BASE_URL"
#   emulator Android : http://10.0.2.2:3000/api
#   HP fisik (Wi-Fi) : http://<IP-laptop>:3000/api
flutter run --dart-define-from-file=env/dev.json
```

Build release Android hanya mengizinkan HTTPS (cleartext diblokir), jadi server production wajib HTTPS.

## Pemetaan fitur → endpoint

| Fitur | Repository (Data) | Endpoint |
|---|---|---|
| Login / registrasi / restore sesi | `AuthRepositoryApi` | `POST /auth/login`, `POST /auth/register`, `GET /auth/me` |
| Push notification | `DeviceRepositoryApi` | `POST /devices`, `DELETE /devices/:token` |
| Profil | `ProfileRepositoryApi` | `GET/PUT /users/me` |
| Kategori, tempat, ulasan, titik peta | `CategoryRepositoryApi` | `GET /kategori`, `GET /kategori/:id/tempat`, `GET /tempat`, `GET /tempat/:id`, `GET /tempat/:id/ulasan`, `POST /ulasan` |
| Tiket & pembayaran | `TicketRepositoryApi` | `GET /tiket/harga`, `POST /tiket/beli`, `GET /pesanan/saya`, `GET /pesanan/:kode`, `POST /pesanan/:kode/bayar`, `GET /pesanan/:kode/status`, `POST /pesanan/:kode/batal`, `GET /tiket/saya`, `GET /tiket/:kode` |
| Rekomendasi AI terdekat | `RekomendasiRepositoryApi` | `POST /ai/rekomendasi-terdekat` (backend → AI Service → Gemini) |
| Kamera dokumentasi (admin) | `PlacePhotoRepositoryApi` | `POST /admin/tempat/:id/foto` (multipart `foto`) |

Rute simulasi jalan kaki di peta (fallback GPS) tetap lokal (`TourRepositoryMemory`).

## Alur pembelian & pembayaran (Midtrans Snap / DOKU)

1. Halaman Beli Tiket memuat `GET /tiket/harga`: jam pembelian & tanggal default dari server (WIB), bukan jam perangkat.
2. "Lanjutkan pembayaran" → `POST /tiket/beli` (pesanan) → halaman **Detail Pembelian** (kode order, total, batas bayar, status).
3. "Pilih Metode Pembayaran" → `POST /pesanan/:kode/bayar` → halaman pembayaran resmi gateway (Snap) dibuka (`url_launcher`).
4. Aplikasi hanya membaca `GET /pesanan/:kode/status` (backend memverifikasi webhook / Status API gateway).
   Kembali dari halaman pembayaran tidak dianggap bukti bayar.
5. `DIBAYAR` → bukti pembelian + QR (`qr_flutter`) dari token server. Tiket yang sudah lewat tanggalnya tidak menampilkan QR.

## Autentikasi & keamanan

- Token JWT disimpan di secure storage (`TokenStorage`) dan dikirim `AuthInterceptor`.
- 401 dari server → sesi dihapus & kembali ke login (tanpa loop).
- Role (`admin`/`pengunjung`) dan status akun disegarkan dari `GET /auth/me` saat aplikasi dibuka.
- Pemeriksaan role di aplikasi hanya untuk UX; otorisasi final selalu di backend.

## Pengujian

```bash
flutter test                       # unit, widget, dan repository API (MockClient)
# Uji kontrak langsung terhadap backend yang berjalan (gunakan DB test!):
flutter test test/live --dart-define=LIVE_API_BASE_URL=http://127.0.0.1:3997/api \
  --dart-define=LIVE_ADMIN_EMAIL=... --dart-define=LIVE_ADMIN_PASSWORD=...
```
