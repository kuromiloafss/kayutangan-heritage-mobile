// Repository mode API terhadap kontrak backend-utama (lihat
// backend-utama/README.md). HTTP dipalsukan dengan MockClient.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kayutangan_heritage/core/config/app_config.dart';
import 'package:kayutangan_heritage/core/di/app_dependencies.dart';
import 'package:kayutangan_heritage/core/error/app_exception.dart';
import 'package:kayutangan_heritage/core/network/api_client.dart';
import 'package:kayutangan_heritage/core/network/interceptors/auth_interceptor.dart';
import 'package:kayutangan_heritage/core/services/notification_payload.dart';
import 'package:kayutangan_heritage/core/services/notification_service.dart';
import 'package:kayutangan_heritage/core/storage/preferences_storage.dart';
import 'package:kayutangan_heritage/core/storage/secure_storage.dart';
import 'package:kayutangan_heritage/core/storage/token_storage.dart';
import 'package:kayutangan_heritage/features/account/data/repositories/profile_repository_api.dart';
import 'package:kayutangan_heritage/features/account/domain/entities/profile.dart';
import 'package:kayutangan_heritage/features/admin/data/repositories/place_photo_repository_api.dart';
import 'package:kayutangan_heritage/features/admin/domain/entities/place_photo_submission.dart';
import 'package:kayutangan_heritage/features/category/data/repositories/category_repository_api.dart';
import 'package:kayutangan_heritage/features/category/domain/entities/review.dart';
import 'package:kayutangan_heritage/features/category/data/models/catalog_model.dart';
import 'package:kayutangan_heritage/features/category/domain/entities/foto_lampiran.dart';
import 'package:kayutangan_heritage/features/category/domain/entities/jadwal_operasional.dart';
import 'package:kayutangan_heritage/features/map/data/repositories/pencarian_repository_api.dart';
import 'package:kayutangan_heritage/features/map/data/repositories/rekomendasi_repository_api.dart';
import 'package:kayutangan_heritage/features/map/data/repositories/routing_repository_api.dart';
import 'package:kayutangan_heritage/features/map/domain/entities/geo_point.dart';
import 'package:kayutangan_heritage/features/map/domain/entities/rute_jalan.dart';

import 'helpers/fakes.dart';

const _apiConfig = AppConfig(
  apiBaseUrl: 'http://10.0.2.2:3000/api',
  useMockData: false,
  enablePushNotification: false,
  mockAdminEmail: '',
  requestTimeout: Duration(seconds: 2),
);

http.Response _ok(Object? data, {int status = 200, Map<String, Object?> extra = const {}}) =>
    http.Response(
      jsonEncode({'success': true, 'message': 'OK', 'data': data, ...extra}),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

http.Response _fail(int status, String code, String message) => http.Response(
  jsonEncode({'success': false, 'message': message, 'error': {'code': code}}),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

ApiClient _client(MockClientHandler handler, {TokenStorage? tokens}) => ApiClient(
  baseUrl: _apiConfig.apiBaseUrl,
  httpClient: MockClient(handler),
  interceptors: [if (tokens != null) AuthInterceptor(tokenStorage: tokens)],
);

void main() {
  // Sebagian alur (logout -> reset state) memakai binding Flutter, yang di
  // aplikasi sungguhan selalu sudah diinisialisasi oleh runApp().
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppConfig.resolveMediaUrl', () {
    test('path relatif upload menjadi URL host backend', () {
      expect(
        _apiConfig.resolveMediaUrl('/uploads/tempat/a.png'),
        'http://10.0.2.2:3000/uploads/tempat/a.png',
      );
      expect(_apiConfig.resolveMediaUrl('https://cdn.test/x.png'), 'https://cdn.test/x.png');
      expect(_apiConfig.resolveMediaUrl(''), isNull);
      expect(testConfig.resolveMediaUrl('/uploads/a.png'), isNull);
    });
  });

  group('ApiClient', () {
    test('pesan 403 dari server diteruskan; body error non-JSON tidak dianggap parsing', () async {
      final forbidden = _client((_) async => _fail(403, 'FORBIDDEN', 'Akun Anda dinonaktifkan.'));
      await expectLater(
        forbidden.get('/auth/me'),
        throwsA(isA<ForbiddenException>().having((e) => e.userMessage, 'userMessage', 'Akun Anda dinonaktifkan.')),
      );
      final proxy = _client((_) async => http.Response('<html>Bad Gateway</html>', 502));
      await expectLater(proxy.get('/x'), throwsA(isA<ServerException>()));
    });

    test('multipart membawa header Authorization dari interceptor', () async {
      final tokens = TokenStorage(InMemorySecureStorage());
      await tokens.saveAccessToken('jwt-admin');
      late http.BaseRequest captured;
      final client = ApiClient(
        baseUrl: _apiConfig.apiBaseUrl,
        httpClient: MockClient.streaming((request, body) async {
          captured = request;
          await body.drain<void>();
          return http.StreamedResponse(
            Stream.value(utf8.encode(jsonEncode({'success': true, 'data': {'id': 1}}))),
            201,
          );
        }),
        interceptors: [AuthInterceptor(tokenStorage: tokens)],
      );
      final repository = PlacePhotoRepositoryApi(
        client,
        fileFromPath: (field, path) async =>
            http.MultipartFile.fromBytes(field, [0xff, 0xd8, 0xff, 0xe0], filename: 'foto.jpg'),
      );
      await repository.submit(
        PlacePhotoSubmission(
          placeId: '12',
          placeName: 'Rumah Kolonial',
          localPath: '/tmp/foto.jpg',
          sizeBytes: 4,
          capturedAt: DateTime(2026, 11, 28),
        ),
      );
      expect(captured.method, 'POST');
      expect(captured.url.path, '/api/admin/tempat/12/foto');
      expect(captured.headers['Authorization'], 'Bearer jwt-admin');
      expect(captured, isA<http.MultipartRequest>());
      expect((captured as http.MultipartRequest).files.single.field, 'foto');
      expect(await repository.getSubmissions(), hasLength(1));
    });
  });

  group('CategoryRepositoryApi', () {
    test('memetakan kategori, tempat, foto, ulasan & mengirim ulasan', () async {
      late Map<String, dynamic> reviewBody;
      final repository = CategoryRepositoryApi(
        _client((request) async {
          switch ('${request.method} ${request.url.path}') {
            case 'GET /api/kategori':
              return _ok([
                {'id': 3, 'nama_kategori': 'Sejarah', 'icon_kategori': '🏛️', 'jumlah_tempat': 1},
              ]);
            case 'GET /api/tempat':
              return _ok([
                {'id': 1, 'nama_tempat': 'A', 'kategori_id': 8, 'nama_kategori': 'Kuliner', 'deskripsi': 'd', 'latitude': -7.97, 'longitude': 112.63, 'rating_rata': 3.5},
                {'id': 2, 'nama_tempat': 'B', 'nama_kategori': 'Sejarah', 'deskripsi': 'd', 'latitude': null, 'longitude': null, 'rating_rata': 4.8},
              ]);
            case 'GET /api/tempat/5':
              return _ok({
                'id': 5,
                'nama_tempat': 'Rumah Kolonial 1870',
                'kategori_id': 3,
                'nama_kategori': 'Sejarah',
                'deskripsi': 'Rumah tua',
                'jam_operasional': '08.00 - 17.00',
                'latitude': '-7.97840000',
                'longitude': 112.6304,
                'foto_utama': '/uploads/tempat/a.png',
                'rating_rata': null,
                'foto': [
                  {'id': 1, 'url_foto': '/uploads/tempat/a.png'},
                  {'id': 2, 'url_foto': '/uploads/tempat/b.png'},
                ],
              });
            case 'GET /api/tempat/6':
              return _fail(404, 'NOT_FOUND', 'Tempat tidak ditemukan.');
            case 'GET /api/tempat/5/ulasan':
              return _ok({
                'ringkasan': {'rating_rata': 4.5, 'jumlah_ulasan': 1},
                'items': [
                  {'nama_pengguna': 'Budi', 'rating': 4, 'komentar': 'Bagus', 'created_at': '2026-11-27T10:00:00.000Z'},
                ],
              });
            case 'POST /api/ulasan':
              reviewBody = jsonDecode(request.body) as Map<String, dynamic>;
              return _ok({'id': 9}, status: 201);
          }
          return _fail(500, 'INTERNAL_ERROR', 'x');
        }),
        _apiConfig.resolveMediaUrl,
      );

      final categories = await repository.getCategories();
      expect(categories.first.title, 'Sejarah');
      expect(categories.first.emoji, '🏛️');
      expect(categories.last.id, CategoryRepositoryApi.reviewsCategoryId);
      expect(await repository.getCategories(homeOnly: true), hasLength(1));

      final tour = await repository.getTourPlaces();
      expect(tour.map((p) => p.id), ['1']); // hanya yang punya koordinat
      expect(tour.single.categoryKey, '8'); // ID kategori, bukan nama
      expect(tour.single.markerIconKey, 'culinary'); // ikon dari nama
      expect(tour.single.categoryName, 'Kuliner');
      expect(tour.single.isNetwork, isFalse); // tanpa foto -> asset bawaan

      final byRating = await repository.getPlacesByCategory('reviews');
      expect(byRating.map((p) => p.id), ['2', '1']);

      final detail = (await repository.getPlaceById('5'))!;
      expect(detail.categoryKey, '3');
      expect(detail.markerIconKey, 'history');
      expect(detail.latitude, closeTo(-7.9784, 1e-9));
      expect(detail.isNetwork, isTrue);
      expect(detail.imagePath, 'http://10.0.2.2:3000/uploads/tempat/a.png');
      expect(detail.galleryImages, hasLength(2));
      expect(detail.initialRating, 0);
      expect(await repository.getPlaceById('6'), isNull);

      final reviews = await repository.getReviews('5');
      expect(reviews.single.userName, 'Budi');
      expect(reviews.single.rating, 4);

      await repository.addReview(
        '5',
        Review(userName: 'diabaikan', rating: 4.6, createdAt: DateTime(2026), comment: 'Mantap sekali'),
      );
      expect(reviewBody, {'tempat_id': 5, 'rating': 5, 'komentar': 'Mantap sekali'});
    });
  });

  test('ProfileRepositoryApi mengirim tanggal YYYY-MM-DD & tidak mengirim telepon kosong', () async {
    late Map<String, dynamic> body;
    final repository = ProfileRepositoryApi(
      _client((request) async {
        if (request.method == 'PUT') body = jsonDecode(request.body) as Map<String, dynamic>;
        return _ok({
          'nama_lengkap': 'Nina',
          'email': 'nina@example.com',
          'nomor_telepon': '0812',
          'tanggal_lahir': '2001-05-17',
          'domisili': 'Malang',
        });
      }),
    );
    final saved = await repository.saveProfile(
      Profile(name: 'Nina', email: 'nina@example.com', phone: '', birthDate: DateTime(2001, 5, 17), domicile: 'Malang'),
    );
    expect(body, {'nama_lengkap': 'Nina', 'email': 'nina@example.com', 'tanggal_lahir': '2001-05-17', 'domisili': 'Malang'});
    expect(saved.birthDate, DateTime(2001, 5, 17));
  });

  test('CatalogModel: jadwal operasional, status (WIB), galeri & foto ulasan', () {
    String? resolve(String? path) => path == null ? null : 'http://10.0.2.2:3000$path';
    final place = CatalogModel.place(
      {
        'id': 7,
        'nama_tempat': 'Kopi Jadwal',
        'kategori_id': 3,
        'nama_kategori': 'Kuliner',
        'deskripsi': 'Kedai',
        'jam_operasional': 'Dapur tutup 21.30',
        'foto_utama': '/uploads/tempat/b.png',
        'latitude': -7.98,
        'longitude': 112.63,
        'jadwal_operasional': {
          'mingguan': [
            {'hari': 1, 'tutup': false, 'buka_24_jam': false, 'jam_buka': '08:00', 'jam_tutup': '22:00'},
            {'hari': 5, 'tutup': false, 'buka_24_jam': false, 'jam_buka': '18:00', 'jam_tutup': '02:00'},
            {'hari': 7, 'tutup': true, 'buka_24_jam': false, 'jam_buka': null, 'jam_tutup': null},
          ],
          'khusus': [
            {'tanggal': '2030-01-01', 'tutup': true, 'buka_24_jam': false, 'jam_buka': null, 'jam_tutup': null, 'keterangan': 'Tahun baru'},
          ],
          'catatan': 'Dapur tutup 21.30',
        },
        'status_operasional': {'status': 'akan_tutup', 'label': 'Akan Tutup', 'keterangan': 'Tutup 20 menit lagi (22:00)', 'jadwal_khusus': null},
      },
      resolve,
      photos: [
        {'id': 2, 'url_foto': '/uploads/tempat/b.png'},
        {'id': 1, 'url_foto': '/uploads/tempat/a.png'},
      ],
    );
    expect(place.statusOperasional!.status, StatusBuka.akanTutup);
    expect(place.statusOperasional!.sedangBuka, isTrue);
    expect(place.jadwal!.untukHari(1)!.jamBuka, '08:00');
    expect(place.jadwal!.untukHari(5)!.lewatTengahMalam, isTrue);
    expect(place.jadwal!.untukHari(7)!.tutup, isTrue);
    expect(place.jadwal!.untukHari(3), isNull);
    expect(place.jadwal!.khusus.single.keterangan, 'Tahun baru');
    expect(place.jadwal!.catatan, 'Dapur tutup 21.30');
    expect(place.operationalHours, 'Akan Tutup · Tutup 20 menit lagi (22:00)');
    expect(place.galleryImages, ['http://10.0.2.2:3000/uploads/tempat/b.png', 'http://10.0.2.2:3000/uploads/tempat/a.png']);

    final lama = CatalogModel.place({'id': 1, 'nama_tempat': 'Lama', 'deskripsi': 'x', 'jam_operasional': '08.00-17.00'}, resolve);
    expect(lama.statusOperasional, isNull);
    expect(lama.operationalHours, '08.00-17.00', reason: 'data lama tetap terbaca');

    final review = CatalogModel.review({
      'id': 9,
      'user_id': 4,
      'nama_pengguna': 'Ani',
      'rating': 5,
      'komentar': 'Bagus',
      'created_at': '2026-11-29T01:00:00.000Z',
      'updated_at': '2026-11-29T02:00:00.000Z',
      'foto': [
        {'id': 1, 'url_foto': '/uploads/ulasan/1.png'},
      ],
    }, resolve);
    expect(review.id, '9');
    expect(review.userId, '4');
    expect(review.edited, isTrue);
    expect(review.photoUrls, ['http://10.0.2.2:3000/uploads/ulasan/1.png']);
  });

  test('ulasan dengan foto dikirim multipart (rating, komentar, file); hapus ulasan → DELETE', () async {
    final requests = <http.BaseRequest>[];
    String? multipartBody;
    final repository = CategoryRepositoryApi(
      _client((request) async {
        requests.add(request);
        if (request.url.path == '/api/ulasan' && request.method == 'POST') {
          multipartBody = utf8.decode(request.bodyBytes, allowMalformed: true);
          return _ok({'id': 1}, status: 201);
        }
        return _ok(null);
      }),
      (path) => path,
    );
    final png = FotoLampiran(name: 'a.png', bytes: base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=='));
    await repository.addReview(
      '5',
      Review(userName: 'x', rating: 4, createdAt: DateTime(2026), comment: 'Mantap sekali'),
      photos: [png, png],
    );
    expect(requests.single.headers['content-type'], startsWith('multipart/form-data'));
    expect(multipartBody, contains('name="tempat_id"\r\n\r\n5'));
    expect(multipartBody, contains('name="rating"\r\n\r\n4'));
    expect(multipartBody, contains('name="komentar"\r\n\r\nMantap sekali'));
    expect('name="foto"'.allMatches(multipartBody!).length, 2);

    await repository.deleteReview('9');
    expect(requests.last.method, 'DELETE');
    expect(requests.last.url.path, '/api/ulasan/9');
  });

  test('PencarianRepositoryApi: tempat resmi (q) + lokasi umum terpisah; lokasi umum gagal tidak menggagalkan', () async {
    final paths = <String>[];
    var externalFails = false;
    final repository = PencarianRepositoryApi(
      _client((request) async {
        paths.add('${request.url.path}?${request.url.query}');
        if (request.url.path == '/api/lokasi/cari') {
          if (externalFails) return _fail(503, 'GEOCODING_UNAVAILABLE', 'Pencarian lokasi umum sedang tidak tersedia.');
          return _ok({
            'tersedia': true,
            'items': [
              {'nama': 'Alun-Alun Malang', 'alamat': 'Kiduldalem', 'latitude': -7.9826, 'longitude': 112.6308, 'sumber': 'eksternal'},
            ],
          });
        }
        return _ok([
          {'id': 3, 'nama_tempat': 'Kopi Lonceng', 'kategori_id': 2, 'nama_kategori': 'Kuliner', 'deskripsi': 'Kopi', 'latitude': -7.98, 'longitude': 112.63},
        ]);
      }),
      (path) => path,
    );
    var hasil = await repository.cari('kopi');
    expect(paths, containsAll(['/api/tempat?q=kopi', '/api/lokasi/cari?q=kopi']));
    expect(hasil.tempat.single.title, 'Kopi Lonceng');
    expect(hasil.lokasiLain.single.nama, 'Alun-Alun Malang');
    expect(hasil.lokasiLain.single.point.latitude, -7.9826);
    expect(hasil.eksternalTersedia, isTrue);

    externalFails = true;
    hasil = await repository.cari('kopi');
    expect(hasil.tempat, hasLength(1));
    expect(hasil.lokasiLain, isEmpty);
    expect(hasil.eksternalError, isNotNull);
  });

  test('RekomendasiRepositoryApi: koordinat & radius dikirim, data tempat + jarak server dipetakan', () async {
    late Map<String, dynamic> body;
    final repository = RekomendasiRepositoryApi(
      _client((request) async {
        expect(request.url.path, '/api/ai/rekomendasi-terdekat');
        body = jsonDecode(request.body) as Map<String, dynamic>;
        return _ok({
          'sumber': 'ai',
          'pesan': '1 tempat terdekat dalam radius 1,5 km.',
          'radius_meter': 1500,
          'rekomendasi': [
            {
              'tempat': {
                'id': 4,
                'nama_tempat': 'Kopi Lonceng',
                'nama_kategori': 'Kuliner',
                'deskripsi': 'Kopi',
                'latitude': -7.98,
                'longitude': 112.63,
                'status_operasional': {'status': 'buka', 'label': 'Buka', 'keterangan': 'Buka hingga 21:00'},
              },
              'jarak_meter': 230,
              'jarak_teks': '230 m',
              'alasan': 'Cocok untuk ngopi.',
              'alasan_sumber': 'ai',
            },
          ],
        });
      }),
      (path) => path,
    );
    final hasil = await repository.terdekat(lokasi: const GeoPoint(latitude: -7.9830001234, longitude: 112.6315), radiusMeter: 1500, preferensi: 'kopi');
    expect(body, {'latitude': -7.983, 'longitude': 112.6315, 'radius': 1500, 'preferensi': 'kopi'});
    expect(hasil.dariAi, isTrue);
    expect(hasil.items.single.place.title, 'Kopi Lonceng');
    expect(hasil.items.single.jarakMeter, 230);
    expect(hasil.items.single.place.statusOperasional!.status, StatusBuka.buka);
    expect(hasil.items.single.alasanDariAi, isTrue);
  });

  test('RoutingRepositoryApi: query titik & mode, geometri jalan penuh, pemetaan error', () async {
    late Uri requested;
    var reply = _ok({
      'mode': 'kendaraan',
      'jarak_meter': 984,
      'durasi_detik': 65,
      'geometri': [
        [-7.9826, 112.6308],
        [-7.9824, 112.6307],
        [-7.9823, 112.6304],
        [-7.9821, 112.6302],
      ],
      'sumber': 'osrm',
    });
    final repo = RoutingRepositoryApi(
      _client((request) async {
        requested = request.url;
        return reply;
      }),
    );
    final route = await repo.cariRute(
      titik: const [GeoPoint(latitude: -7.9826, longitude: 112.6308), GeoPoint(latitude: -7.9821, longitude: 112.6302)],
      mode: ModeRute.kendaraan,
    );
    expect(requested.path, '/api/routing');
    expect(requested.queryParameters['mode'], 'kendaraan');
    expect(requested.queryParameters['titik'], '-7.982600,112.630800;-7.982100,112.630200');
    expect(route.geometry, hasLength(4));
    expect(route.distanceMeters, 984);
    expect(route.durationSeconds, 65);

    const titik = [GeoPoint(latitude: 0, longitude: 0), GeoPoint(latitude: 1, longitude: 1)];
    reply = _fail(404, 'ROUTE_NOT_FOUND', 'Rute melalui jalan tidak ditemukan untuk titik tersebut.');
    await expectLater(
      repo.cariRute(titik: titik, mode: ModeRute.jalan),
      throwsA(isA<NotFoundException>().having((e) => e.userMessage, 'pesan', contains('tidak ditemukan'))),
    );
    reply = _fail(503, 'ROUTING_UNAVAILABLE', 'Layanan rute sedang tidak tersedia.');
    await expectLater(repo.cariRute(titik: titik, mode: ModeRute.jalan), throwsA(isA<FeatureUnavailableException>()));
  });

  group('AppDependencies mode API (auth, perangkat, sesi kedaluwarsa)', () {
    late List<String> calls;
    late _FakeNotificationService notifications;
    late InMemorySecureStorage storage;
    late int meStatus;

    AppDependencies build() => AppDependencies.create(
      config: _apiConfig,
      secureStorage: storage,
      preferences: InMemoryPreferencesStorage(),
      locationService: FakeLocationService(),
      cameraService: FakeCameraService(),
      notificationService: notifications,
      httpClient: MockClient((request) async {
        final auth = request.headers['Authorization'];
        calls.add('${request.method} ${request.url.path}${auth == null ? '' : ' [$auth]'}');
        switch ('${request.method} ${request.url.path}') {
          case 'POST /api/auth/login':
            return _ok({
              'token': 'jwt-1',
              'user': {'id': 7, 'nama_lengkap': 'Nina', 'email': 'nina@example.com', 'role': 'admin'},
            });
          case 'GET /api/auth/me':
            return meStatus == 200
                ? _ok({'id': 7, 'nama_lengkap': 'Nina', 'email': 'nina@example.com', 'role': 'pengunjung'})
                : _fail(meStatus, 'UNAUTHORIZED', 'Sesi tidak valid.');
          case 'POST /api/devices':
            return _ok(null);
          case 'GET /api/tiket/saya':
            return _fail(401, 'UNAUTHORIZED', 'Sesi tidak valid.');
        }
        if (request.method == 'DELETE' && request.url.path.startsWith('/api/devices/')) {
          return auth == null ? _fail(401, 'UNAUTHORIZED', 'x') : _ok(null);
        }
        return _fail(404, 'NOT_FOUND', 'x');
      }),
    );

    setUp(() {
      calls = [];
      notifications = _FakeNotificationService();
      storage = InMemorySecureStorage();
      meStatus = 200;
    });

    test('login menyimpan token; perangkat didaftarkan & dilepas saat logout', () async {
      final deps = build();
      addTearDown(deps.dispose);
      expect(
        await deps.authViewModel.login(identifier: 'nina@example.com', password: 'Rahasia123', languageCode: 'id'),
        isTrue,
      );
      expect(deps.authViewModel.isAdmin, isTrue);
      expect(await deps.tokenStorage.readAccessToken(), 'jwt-1');

      notifications.emit('fcm-registration-id-0123456789');
      await pumpEventQueue();
      expect(calls, contains('POST /api/devices [Bearer jwt-1]'));

      await deps.logout();
      expect(calls.last, startsWith('DELETE /api/devices/fcm-registration-id-0123456789 [Bearer jwt-1]'));
      expect(await deps.tokenStorage.readAccessToken(), isNull);
      expect(deps.sessionStore.isLoggedIn, isFalse);
    });

    test('restore sesi menyegarkan role dari /auth/me; 401 menghapus sesi', () async {
      final first = build();
      await first.authViewModel.login(identifier: 'nina@example.com', password: 'Rahasia123', languageCode: 'id');
      first.dispose();

      final second = build();
      addTearDown(second.dispose);
      await second.authViewModel.restoreSession();
      expect(second.authViewModel.user?.email, 'nina@example.com');
      expect(second.authViewModel.isAdmin, isFalse); // role terbaru dari server

      meStatus = 401;
      final third = build();
      addTearDown(third.dispose);
      await third.authViewModel.restoreSession();
      expect(third.authViewModel.isLoggedIn, isFalse);
      expect(await third.tokenStorage.readAccessToken(), isNull);
    });

    test('401 saat sesi aktif: logout sekali tanpa loop', () async {
      final deps = build();
      addTearDown(deps.dispose);
      await deps.authViewModel.login(identifier: 'nina@example.com', password: 'Rahasia123', languageCode: 'id');
      notifications.registrationId = 'fcm-registration-id-0123456789';

      await deps.ticketViewModel.ambilDataTiketSaya();
      await pumpEventQueue();

      expect(deps.sessionStore.isLoggedIn, isFalse);
      expect(calls.where((c) => c.startsWith('DELETE /api/devices')), isEmpty);
      expect(calls.where((c) => c.startsWith('GET /api/tiket/saya')), hasLength(1));
    });
  });
}

class _FakeNotificationService implements NotificationService {
  String? registrationId;
  final _controller = StreamController<String>.broadcast();

  void emit(String id) {
    registrationId = id;
    _controller.add(id);
  }

  @override
  NotificationServiceStatus get status => NotificationServiceStatus.ready;

  @override
  String? get deviceRegistrationId => registrationId;

  @override
  Stream<String> get onDeviceRegistered => _controller.stream;

  @override
  Stream<NotificationPayload> get onForegroundMessage => const Stream.empty();

  @override
  Stream<NotificationPayload> get onNotificationOpened => const Stream.empty();

  @override
  Future<void> initialize() async {}

  @override
  Future<void> requestPermission() async {}

  @override
  Future<void> dispose() async => _controller.close();
}
