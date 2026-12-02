// Uji kontrak LANGSUNG: repository Flutter mode API vs backend-utama yang
// sedang berjalan (gunakan database TEST, bukan database utama).
//
// Dilewati kecuali dijalankan dengan:
//   flutter test test/live --dart-define=LIVE_API_BASE_URL=http://127.0.0.1:3997/api \
//     --dart-define=LIVE_ADMIN_EMAIL=... --dart-define=LIVE_ADMIN_PASSWORD=...
//
// Data awal yang dibutuhkan: akun admin di atas + minimal 1 tempat aktif
// berkoordinat. Test ini tidak memanggil TestWidgetsFlutterBinding agar HTTP
// sungguhan tidak diblokir.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kayutangan_heritage/core/config/app_config.dart';
import 'package:kayutangan_heritage/core/error/app_exception.dart';
import 'package:kayutangan_heritage/core/network/api_client.dart';
import 'package:kayutangan_heritage/core/network/interceptors/auth_interceptor.dart';
import 'package:kayutangan_heritage/core/storage/secure_storage.dart';
import 'package:kayutangan_heritage/core/storage/token_storage.dart';
import 'package:kayutangan_heritage/features/account/data/repositories/profile_repository_api.dart';
import 'package:kayutangan_heritage/features/admin/data/repositories/place_photo_repository_api.dart';
import 'package:kayutangan_heritage/features/admin/domain/entities/place_photo_submission.dart';
import 'package:kayutangan_heritage/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:kayutangan_heritage/features/auth/data/repositories/device_repository_api.dart';
import 'package:kayutangan_heritage/features/category/data/repositories/category_repository_api.dart';
import 'package:kayutangan_heritage/features/category/domain/entities/foto_lampiran.dart';
import 'package:kayutangan_heritage/features/category/domain/entities/review.dart';
import 'package:kayutangan_heritage/features/map/data/repositories/pencarian_repository_api.dart';
import 'package:kayutangan_heritage/features/map/data/repositories/rekomendasi_repository_api.dart';
import 'package:kayutangan_heritage/features/map/domain/entities/geo_point.dart';
import 'package:kayutangan_heritage/features/ticket/data/datasources/ticket_remote_datasource.dart';
import 'package:kayutangan_heritage/features/ticket/data/repositories/ticket_repository_api.dart';
import 'package:kayutangan_heritage/features/ticket/domain/entities/order.dart';
import 'package:kayutangan_heritage/features/ticket/domain/usecases/buat_pesanan.dart';
import 'package:kayutangan_heritage/features/ticket/domain/usecases/hitung_total.dart';
import 'package:kayutangan_heritage/core/utils/phone_classifier.dart';
import 'package:kayutangan_heritage/features/ticket/domain/usecases/cek_status_pesanan.dart';
import 'package:kayutangan_heritage/features/ticket/domain/usecases/mulai_pembayaran.dart';

const _baseUrl = String.fromEnvironment('LIVE_API_BASE_URL');
const _adminEmail = String.fromEnvironment('LIVE_ADMIN_EMAIL');
const _adminPassword = String.fromEnvironment('LIVE_ADMIN_PASSWORD');
// Payment gateway tiruan milik E2E (bukan bagian aplikasi): dipakai untuk menandai
// transaksi lunas sehingga backend memverifikasi via Check Status API.
const _fakePayment = String.fromEnvironment('LIVE_FAKE_PAYMENT_URL');

const _config = AppConfig(
  apiBaseUrl: _baseUrl,
  useMockData: false,
  enablePushNotification: false,
  mockAdminEmail: '',
  requestTimeout: Duration(seconds: 15),
);

({ApiClient client, TokenStorage tokens}) _session() {
  final tokens = TokenStorage(InMemorySecureStorage());
  return (
    client: ApiClient(
      baseUrl: _baseUrl,
      timeout: _config.requestTimeout,
      interceptors: [AuthInterceptor(tokenStorage: tokens)],
    ),
    tokens: tokens,
  );
}

Future<void> _login(({ApiClient client, TokenStorage tokens}) s, String id, String pw) async {
  final session = await AuthRemoteDataSource(s.client).login(identifier: id, password: pw);
  await s.tokens.saveAccessToken(session.accessToken!);
}

void main() {
  final skip = _baseUrl.isEmpty ? 'LIVE_API_BASE_URL tidak diisi' : null;

  test('alur pengunjung & admin end-to-end terhadap backend sungguhan', () async {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final email = 'live$stamp@example.com';
    const password = 'Rahasia123';

    // --- Auth ------------------------------------------------------------
    final visitor = _session();
    final auth = AuthRemoteDataSource(visitor.client);
    // Nomor Malaysia (+60) -> server mengklasifikasikan TURIS (harga Turis).
    await auth.register(
      name: 'Pengunjung Live',
      email: email,
      phone: '+6012${(stamp % 10000000).toString().padLeft(7, '0')}',
      password: password,
    );
    await expectLater(
      auth.register(name: 'Dup', email: email, phone: '+60123456780', password: password),
      throwsA(isA<ValidationException>().having((e) => e.userMessage, 'pesan', contains('terdaftar'))),
    );
    await expectLater(
      auth.login(identifier: email, password: 'salah1234'),
      throwsA(isA<UnauthorizedException>()),
    );
    await _login(visitor, email, password);
    final me = await auth.me();
    expect(me.email, email);
    expect(me.jenisPengguna, JenisPengguna.turis, reason: 'klasifikasi otomatis dari kode negara (server)');
    expect(me.isAdmin, isFalse);

    // --- Profil ------------------------------------------------------------
    final profiles = ProfileRepositoryApi(visitor.client);
    final profile = await profiles.getProfile();
    final saved = await profiles.saveProfile(profile.copyWith(domicile: 'Malang', birthDate: DateTime(2001, 5, 17)));
    expect(saved.domicile, 'Malang');
    expect(saved.birthDate, DateTime(2001, 5, 17));

    // --- Katalog & ulasan --------------------------------------------------
    final catalog = CategoryRepositoryApi(visitor.client, _config.resolveMediaUrl);
    expect(await catalog.getCategories(), isNotEmpty);
    final places = await catalog.getTourPlaces();
    expect(places, isNotEmpty, reason: 'seed minimal 1 tempat berkoordinat');
    final place = places.first;
    final detail = (await catalog.getPlaceById(place.id))!;
    expect(detail.title, place.title);
    await catalog.addReview(place.id, Review(userName: 'x', rating: 5, createdAt: DateTime.now(), comment: 'Tempatnya bagus sekali'));
    expect((await catalog.getReviews(place.id)).first.comment, 'Tempatnya bagus sekali');

    // Ulasan + 2 foto (multipart) → foto tampil di daftar; hapus milik sendiri.
    final png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==');
    await catalog.addReview(
      place.id,
      Review(userName: 'x', rating: 4, createdAt: DateTime.now(), comment: 'Ulasan berfoto $stamp'),
      photos: [FotoLampiran(name: 'a.png', bytes: png), FotoLampiran(name: 'b.png', bytes: png)],
    );
    final berfoto = (await catalog.getReviews(place.id)).firstWhere((r) => r.comment == 'Ulasan berfoto $stamp');
    expect(berfoto.photoUrls, hasLength(2));
    expect(berfoto.photoUrls.first, startsWith('http'), reason: 'URL foto absolut untuk Image.network');
    final fotoRes = await http.get(Uri.parse(berfoto.photoUrls.first));
    expect(fotoRes.statusCode, 200);
    expect(berfoto.userId, me.id);
    await catalog.deleteReview(berfoto.id!);
    expect((await catalog.getReviews(place.id)).any((r) => r.id == berfoto.id), isFalse);

    // Jam operasional terstruktur & status dibaca dari API.
    expect(detail.statusOperasional, isNotNull, reason: 'status Buka/Tutup selalu dikirim server');

    // Pencarian tempat resmi (nama/kategori) + rekomendasi terdekat (jarak dari server).
    final hasilCari = await PencarianRepositoryApi(visitor.client, _config.resolveMediaUrl).cari(place.title);
    expect(hasilCari.tempat.map((p) => p.id), contains(place.id));
    // Fitur Maps (rekomendasi terdekat) ditolak server sebelum punya tiket valid hari ini.
    final rekomendasiRepo = RekomendasiRepositoryApi(visitor.client, _config.resolveMediaUrl);
    final lokasiTempat = GeoPoint(latitude: place.latitude!, longitude: place.longitude!);
    await expectLater(rekomendasiRepo.terdekat(lokasi: lokasiTempat, radiusMeter: 3000), throwsA(isA<ForbiddenException>()));

    // --- Perangkat FCM -----------------------------------------------------
    final devices = DeviceRepositoryApi(visitor.client);
    await devices.register('live-fcm-token-$stamp-abcdefghij');
    await devices.unregister('live-fcm-token-$stamp-abcdefghij');

    // --- Tiket, pesanan & pembayaran (payment gateway) ---------------------------------
    final tickets = TicketRepositoryApi(remote: TicketRemoteDataSource(visitor.client));
    final info = await tickets.getPurchaseInfo();
    expect(info.schedule.isOpen, isTrue, reason: 'jam server E2E di dalam jam pembelian');
    expect(info.paymentAvailable, isTrue);
    expect(info.paymentMethods, isNotEmpty);
    final hitung = HitungTotal(repository: tickets);
    expect(await hitung.execute(category: VisitorCategory.tourist), 15000);
    final order = await BuatPesanan(repository: tickets).execute(
      visitorName: 'Pengunjung Live',
      visitDate: info.schedule.today,
      visitTime: '10:00',
    );
    expect(order.totalPrice, 15000);
    expect(order.status, OrderStatus.awaitingPayment);
    expect(order.ticketCode, isNull);

    final bayar = await MulaiPembayaran(repository: tickets).execute(order: order, methodCode: 'other_qris');
    // QRIS lewat Core API: QR tampil di aplikasi, nominal sama dengan total pesanan.
    expect(bayar.payment!.instruction?.type, PaymentInstructionType.qris);
    expect(bayar.payment!.instruction?.qrString, isNotEmpty);
    expect(bayar.payment!.amount, order.totalPrice);
    final cek = CekStatusPesanan(repository: tickets);
    final pending = await cek.execute(order.code);
    expect(pending.order.status, OrderStatus.awaitingPayment);
    expect(pending.ticket, isNull);
    expect(await tickets.getMyTickets(), isEmpty, reason: 'belum dibayar = belum ada tiket');

    // Pembayaran diselesaikan di gateway (tiruan); backend memverifikasi sendiri ke gateway.
    final tandai = await http.post(
      Uri.parse('$_fakePayment/__uji/bayar'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'invoice': bayar.payment!.invoiceNumber}),
    );
    expect(tandai.statusCode, 200);
    await Future<void>.delayed(const Duration(milliseconds: 5500)); // jeda cek status server
    final lunas = await cek.execute(order.code);
    expect(lunas.order.isPaid, isTrue);
    expect(lunas.ticket, isNotNull);
    expect(lunas.ticket!.qrData, startsWith('KHT1.'));
    expect((await tickets.getMyTickets()).map((t) => t.ticketCode), contains(lunas.ticket!.ticketCode));

    // Tiket valid hari ini -> akses Maps (dicek server) & rekomendasi terdekat terbuka.
    expect((await tickets.checkMapAccess()).granted, isTrue);
    final rekomendasi = await rekomendasiRepo.terdekat(lokasi: lokasiTempat, radiusMeter: 3000);
    expect(rekomendasi.items.map((i) => i.place.id), contains(place.id));
    expect(rekomendasi.items.firstWhere((i) => i.place.id == place.id).jarakMeter, lessThan(5));
    // 1 akun = 1 tiket per tanggal: pembelian kedua di tanggal yang sama ditolak.
    await expectLater(
      BuatPesanan(repository: tickets).execute(
        visitorName: 'Pengunjung Live',
        visitDate: info.schedule.today,
        visitTime: '11:00',
      ),
      throwsA(isA<ValidationException>()),
    );

    // Scan QR: pengunjung ditolak; admin check-in lalu re-entry (endpoint scanner web).
    Future<http.Response> scan(String token) => http.post(
      Uri.parse('$_baseUrl/admin/tiket/scan/konfirmasi'),
      headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
      body: jsonEncode({'qr': lunas.ticket!.qrData}),
    );
    expect((await scan((await visitor.tokens.readAccessToken())!)).statusCode, 403);
    final admin = _session();
    await _login(admin, _adminEmail, _adminPassword);
    final adminToken = (await admin.tokens.readAccessToken())!;
    expect(jsonDecode((await scan(adminToken)).body)['data']['hasil'], 'CHECK_IN');
    expect(jsonDecode((await scan(adminToken)).body)['data']['hasil'], 'RE_ENTRY_DIIZINKAN');

    // --- Upload foto (kamera admin) ----------------------------------------
    final dir = await Directory.systemTemp.createTemp('kh-live');
    final file = File('${dir.path}/foto.png')
      ..writeAsBytesSync(base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=='));
    final submission = PlacePhotoSubmission(
      placeId: place.id,
      placeName: place.title,
      localPath: file.path,
      sizeBytes: file.lengthSync(),
      capturedAt: DateTime.now(),
    );
    await expectLater(
      PlacePhotoRepositoryApi(visitor.client).submit(submission),
      throwsA(isA<ForbiddenException>()),
    );
    await PlacePhotoRepositoryApi(admin.client).submit(submission);
    final withPhoto = (await catalog.getPlaceById(place.id))!;
    expect(withPhoto.isNetwork, isTrue);
    expect(withPhoto.imagePath, startsWith(Uri.parse(_baseUrl).origin));
    final image = await http.get(Uri.parse(withPhoto.galleryImages.last));
    expect(image.statusCode, 200);
    dir.deleteSync(recursive: true);
  }, skip: skip, timeout: const Timeout(Duration(minutes: 2)));
}
