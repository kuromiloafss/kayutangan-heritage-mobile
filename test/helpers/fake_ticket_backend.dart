// Backend tiket tiruan untuk test (MockClient) — mengikuti kontrak
// backend-utama (/tiket/*, /pesanan/*). Status pembayaran hanya berubah lewat
// [konfirmasiGateway] (mensimulasikan webhook terverifikasi di server).
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class FakeTicketBackend {
  /// Jam kunjungan HARI INI sudah berakhir (mis. server pukul 20.00 WIB, Selasa).
  bool kunjunganHariIniBerakhir;
  String hariIni;
  String waktuServer;
  bool pembayaranTersedia;

  /// Klasifikasi akun di server (LOKAL/TURIS dari kode negara nomor telepon).
  /// Server menentukan kategori tiket dari sini, BUKAN dari body aplikasi.
  String jenisPengguna;
  final List<http.Request> requests = [];
  final Map<String, Map<String, dynamic>> pesanan = {};
  final Map<String, Map<String, dynamic>> tiket = {};
  int _seq = 0;

  FakeTicketBackend({
    this.kunjunganHariIniBerakhir = false,
    this.hariIni = '2026-12-01',
    this.waktuServer = '2026-12-01T03:00:00.000Z', // 10.00 WIB
    this.pembayaranTersedia = true,
    this.jenisPengguna = 'TURIS',
  });

  Map<String, dynamic> get user => {
    'id': 7,
    'nama_lengkap': 'Nina',
    'email': 'nina@example.com',
    'nomor_telepon': jenisPengguna == 'LOKAL' ? '+6281234567890' : '+60123456789',
    'role': 'pengunjung',
    'jenis_pengguna': jenisPengguna,
  };

  http.Client get client => MockClient(handle);

  static http.Response ok(Object? data, {int status = 200}) => http.Response(
    jsonEncode({'success': true, 'message': 'OK', 'data': data}),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  static http.Response fail(int status, String code, String message) => http.Response(
    jsonEncode({'success': false, 'message': message, 'error': {'code': code}}),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  Map<String, dynamic> info() => {
    'harga': {'Lokal': 5000, 'Turis': 15000},
    'biaya_tambahan': 0,
    'batas_bayar_menit': 10,
    'maks_tiket_per_pesanan': 1,
    'maks_hari_pemesanan': 90,
    'penyedia_pembayaran': 'Midtrans',
    'pembayaran_tersedia': pembayaranTersedia,
    'metode_pembayaran': [
      {'kode': 'qris', 'nama': 'QRIS', 'grup': 'QRIS'},
      {'kode': 'bca_va', 'nama': 'BCA Virtual Account', 'grup': 'Virtual Account'},
      {'kode': 'gopay', 'nama': 'GoPay', 'grup': 'E-Wallet'},
    ],
    // Pembelian 24 jam; jam kunjungan sesuai HARI pada tanggal kunjungan.
    'jadwal_pembelian': {
      'buka': true,
      'zona_waktu': 'Asia/Jakarta',
      'waktu_server': waktuServer,
      'tanggal_hari_ini': hariIni,
      'tanggal_default': kunjunganHariIniBerakhir ? '2026-12-02' : hariIni,
      'jam_buka': '07:00',
      'jam_tutup': '19:30',
      'kunjungan_hari_ini_berakhir': kunjunganHariIniBerakhir,
      'dibuka_lagi_pada': null,
      'pesan': kunjunganHariIniBerakhir
          ? 'Pembelian tiket tersedia 24 jam. Jam kunjungan hari ini sudah berakhir (19.30 WIB), pilih tanggal kunjungan lain.'
          : 'Pembelian tiket tersedia 24 jam.',
    },
    'jadwal_kunjungan': {
      'zona_waktu': 'Asia/Jakarta',
      'senin_jumat': {'buka': '07:00', 'tutup': '19:30'},
      'sabtu_minggu': {'buka': '07:00', 'tutup': '22:00'},
    },
  };

  /// Simulasi notifikasi payment gateway terverifikasi server: pesanan dibayar & tiket terbit.
  void konfirmasiGateway(String kode, {String status = 'SUCCESS'}) {
    final p = pesanan[kode]!;
    if (status == 'SUCCESS') {
      p['status'] = 'DIBAYAR';
      p['dibayar_pada'] = '2026-12-01T03:05:00.000Z';
      p['pesan_status'] = 'Pembayaran berhasil diverifikasi. Tiket sudah terbit.';
      (p['pembayaran'] as Map)['status'] = 'SUCCESS';
      (p['pembayaran'] as Map)['payment_url'] = null;
      (p['pembayaran'] as Map)['instruksi'] = null;
      (p['pembayaran'] as Map)['dibayar_pada'] = '2026-12-01T03:05:00.000Z';
      final kodeTiket = 'KH-261201-T${_seq.toString().padLeft(5, '0')}';
      p['kode_tiket'] = kodeTiket;
      tiket[kodeTiket] = tiketJson(kodeTiket, kodePesanan: kode, tanggal: p['tanggal_kunjungan'] as String, jumlah: p['jumlah_tiket'] as int);
    } else if (status == 'FAILED') {
      p['status'] = 'GAGAL';
      p['pesan_status'] = 'Pembayaran gagal. Silakan pilih metode pembayaran lain.';
      (p['pembayaran'] as Map)['status'] = 'FAILED';
    } else if (status == 'EXPIRED') {
      p['status'] = 'KEDALUWARSA';
      p['pesan_status'] = 'Batas waktu pembayaran sudah lewat. Silakan pesan ulang.';
      (p['pembayaran'] as Map)['status'] = 'EXPIRED';
    }
  }

  static Map<String, dynamic> tiketJson(
    String kode, {
    String? kodePesanan,
    String tanggal = '2026-12-01',
    int jumlah = 1,
    String status = 'ACTIVE',
    bool qr = true,
    String? checkIn,
  }) => {
    'kode_tiket': kode,
    'kode_pesanan': kodePesanan,
    'nama_pengunjung': 'Nina',
    'tanggal_kunjungan': tanggal,
    'waktu_kunjungan': '09:30',
    'jam_kunjungan': jamKunjungan(tanggal),
    'kategori_pengunjung': 'Turis',
    'jumlah_tiket': jumlah,
    'harga_satuan': 15000,
    'total_harga': 15000 * jumlah,
    'status_pembayaran': 'Berhasil',
    'status_penggunaan': status,
    'berlaku_hari_ini': tanggal == '2026-12-01',
    'qr_tersedia': qr,
    'qr': qr ? 'KHT1.${'A' * 38}${kode.hashCode.abs().toString().padLeft(5, '0').substring(0, 5)}' : null,
    'check_in_pertama': checkIn,
    'metode_pembayaran': 'QRIS',
    'dibayar_pada': '2026-12-01T03:05:00.000Z',
  };

  /// Jam kunjungan untuk tanggal (seperti backend `jam_kunjungan`).
  static Map<String, dynamic> jamKunjungan(String tanggal) {
    final d = DateTime.parse(tanggal);
    final weekend = d.weekday == DateTime.saturday || d.weekday == DateTime.sunday;
    const hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    final tutup = weekend ? '22:00' : '19:30';
    return {
      'tanggal': tanggal,
      'hari': hari[d.weekday - 1],
      'jenis': weekend ? 'weekend' : 'weekday',
      'buka': '07:00',
      'tutup': tutup,
      'teks': '07.00–${tutup.replaceAll(':', '.')} WIB',
    };
  }

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    final path = request.url.path.replaceFirst('/api', '');
    final key = '${request.method} $path';
    // Auth minimal (router aplikasi mewajibkan login untuk halaman tiket).
    if (key == 'POST /auth/login') {
      return ok({
        'token': 'jwt-uji',
        'user': user,
      });
    }
    if (key == 'GET /auth/me') {
      return ok(user);
    }
    if (key == 'POST /devices') return ok(null);
    if (key == 'GET /tiket/harga') return ok(info());
    if (key == 'GET /tiket/cek-akses') {
      // Akses Maps: tiket dibayar, berlaku hari ini, ACTIVE / CHECKED_IN.
      final aktif = tiket.values.where(
        (t) => t['tanggal_kunjungan'] == hariIni && ['ACTIVE', 'CHECKED_IN'].contains(t['status_penggunaan']),
      );
      final mendatang = tiket.values
          .where((t) => (t['tanggal_kunjungan'] as String).compareTo(hariIni) > 0 && t['status_penggunaan'] == 'ACTIVE')
          .toList();
      return ok({
        'akses': aktif.isNotEmpty,
        'kode_tiket': aktif.isEmpty ? null : aktif.first['kode_tiket'],
        'tanggal_hari_ini': hariIni,
        'tiket_berikutnya': aktif.isEmpty && mendatang.isNotEmpty
            ? {'kode_tiket': mendatang.first['kode_tiket'], 'tanggal_kunjungan': mendatang.first['tanggal_kunjungan']}
            : null,
      });
    }
    if (key == 'POST /tiket/beli') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      // Validasi jam kunjungan seperti backend (hari pada tanggal kunjungan).
      final tgl = body['tanggal_kunjungan'] as String;
      final jam = jamKunjungan(tgl);
      if (tgl == hariIni && kunjunganHariIniBerakhir) {
        return fail(422, 'JAM_KUNJUNGAN_BERAKHIR', 'Jam kunjungan hari ini sudah berakhir (19.30 WIB). Silakan pilih tanggal kunjungan lain.');
      }
      final w = (body['waktu_kunjungan'] as String).substring(0, 5);
      if (w.compareTo(jam['buka'] as String) < 0 || w.compareTo(jam['tutup'] as String) > 0) {
        return fail(400, 'VALIDATION_ERROR', 'Jam kunjungan ${jam['hari']} adalah ${jam['teks']}. Pilih waktu di dalam jam kunjungan.');
      }
      // 1 akun = 1 tiket per tanggal kunjungan (seperti backend).
      final sudah = pesanan.values.where(
        (p) => p['tanggal_kunjungan'] == body['tanggal_kunjungan'] && ['MENUNGGU_PEMBAYARAN', 'GAGAL', 'DIBAYAR'].contains(p['status']),
      );
      if (sudah.isNotEmpty) {
        final p = sudah.first;
        return p['status'] == 'DIBAYAR'
            ? fail(409, 'TIKET_SUDAH_ADA', 'Kamu sudah memiliki tiket untuk tanggal ${p['tanggal_kunjungan']}. Satu akun hanya bisa membeli satu tiket per tanggal kunjungan.')
            : fail(409, 'PESANAN_MASIH_AKTIF', 'Kamu masih punya pesanan ${p['kode_pesanan']} untuk tanggal ${p['tanggal_kunjungan']} yang belum dibayar. Selesaikan atau batalkan pesanan itu dulu.');
      }
      _seq++;
      final kode = 'KHO-261201-ORDER${_seq.toString().padLeft(3, '0')}';
      const jumlah = 1;
      // Kategori dari klasifikasi akun (body['kategori_pengunjung'] diabaikan).
      final kategori = jenisPengguna == 'LOKAL' ? 'Lokal' : 'Turis';
      final harga = kategori == 'Lokal' ? 5000 : 15000;
      pesanan[kode] = {
        'kode_pesanan': kode,
        'nama_pemesan': body['nama_pengunjung'],
        'tanggal_kunjungan': body['tanggal_kunjungan'],
        'waktu_kunjungan': body['waktu_kunjungan'],
        'jam_kunjungan': jamKunjungan(body['tanggal_kunjungan'] as String),
        'kategori_pengunjung': kategori,
        'jumlah_tiket': jumlah,
        'harga_satuan': harga,
        'subtotal': harga * jumlah,
        'biaya_tambahan': 0,
        'total': harga * jumlah,
        'status': 'MENUNGGU_PEMBAYARAN',
        'pesan_status': 'Menunggu pembayaran.',
        'batas_bayar': '2026-12-01T03:10:00.000Z',
        'dibayar_pada': null,
        'created_at': '2026-12-01T03:00:00.000Z',
        'kode_tiket': null,
        'pembayaran': null,
        'sumber': 'online',
      };
      return ok(pesanan[kode], status: 201);
    }
    if (key == 'GET /pesanan/saya') return ok(pesanan.values.toList());
    if (key == 'GET /tiket/saya') return ok(tiket.values.toList());

    final mPesanan = RegExp(r'^/pesanan/([A-Z0-9-]+)(/(status|bayar|batal))?$').firstMatch(path);
    if (mPesanan != null) {
      final p = pesanan[mPesanan.group(1)];
      if (p == null) return fail(404, 'NOT_FOUND', 'Pesanan tidak ditemukan.');
      switch (mPesanan.group(3)) {
        case null:
          return ok(p);
        case 'status':
          final kodeTiket = p['kode_tiket'] as String?;
          return ok({...p, 'tiket': kodeTiket == null ? null : tiket[kodeTiket]});
        case 'batal':
          p['status'] = 'DIBATALKAN';
          p['pesan_status'] = 'Pesanan dibatalkan.';
          return ok(p);
        case 'bayar':
          if (!pembayaranTersedia) return fail(503, 'PAYMENT_NOT_CONFIGURED', 'Pembayaran Midtrans belum dikonfigurasi di server.');
          final metode = (jsonDecode(request.body) as Map)['metode'] as String;
          // QRIS & VA: instruksi bayar tampil di aplikasi (Core API); e-wallet: halaman Snap.
          final snap = metode == 'gopay';
          p['pembayaran'] = {
            'invoice_number': '${p['kode_pesanan']}-P1',
            'metode': metode,
            'metode_label': const {'qris': 'QRIS', 'bca_va': 'BCA Virtual Account', 'gopay': 'GoPay'}[metode] ?? metode,
            'provider': 'MIDTRANS',
            'status': 'PENDING',
            'payment_url': snap ? 'https://app.sandbox.midtrans.com/snap/v4/redirection/token-${p['kode_pesanan']}' : null,
            'instruksi': switch (metode) {
              'qris' => {
                'jenis': 'QRIS',
                'qr_string': '00020101021226620014COM.GO-JEK.WWW0118936009140000000005204581253033605802ID6304ABCD',
                'qr_image_url': 'https://api.sandbox.midtrans.com/v2/qris/trx-${p['kode_pesanan']}/qr-code',
                'simulator_url': 'https://simulator.sandbox.midtrans.com/v2/qris/index',
              },
              'bca_va' => {
                'jenis': 'VA',
                'bank': 'BCA',
                'nomor': '12345678901',
                'simulator_url': 'https://simulator.sandbox.midtrans.com/bca/va/index',
              },
              _ => null,
            },
            'jumlah': p['total'],
            'kedaluwarsa_pada': '2026-12-01T03:10:00.000Z',
            'dibayar_pada': null,
          };
          if (p['status'] == 'GAGAL') p['status'] = 'MENUNGGU_PEMBAYARAN';
          return ok(p);
      }
    }
    final mTiket = RegExp(r'^/tiket/([A-Z0-9-]+)$').firstMatch(path);
    if (mTiket != null) {
      final t = tiket[mTiket.group(1)];
      return t == null ? fail(404, 'NOT_FOUND', 'Tiket tidak ditemukan.') : ok(t);
    }
    return fail(404, 'NOT_FOUND', 'Endpoint tidak ditemukan.');
  }
}
