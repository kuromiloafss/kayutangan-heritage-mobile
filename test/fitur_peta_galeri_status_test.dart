// Akses Maps berbasis tiket (HomePage), galeri foto layar penuh, chip status
// Tiket Saya yang konsisten, warna kategori peta, dan warna Rekomendasi AI.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kayutangan_heritage/core/components/app_emoji.dart';
import 'package:kayutangan_heritage/core/components/photo_gallery_viewer.dart';
import 'package:kayutangan_heritage/core/di/app_dependencies.dart';
import 'package:kayutangan_heritage/core/di/app_scope.dart';
import 'package:kayutangan_heritage/core/localization/app_language.dart';
import 'package:kayutangan_heritage/core/routing/app_router.dart';
import 'package:kayutangan_heritage/features/category/data/models/catalog_model.dart';
import 'package:kayutangan_heritage/features/home/presentation/views/home_page.dart';
import 'package:kayutangan_heritage/features/map/presentation/components/category_colors.dart';
import 'package:kayutangan_heritage/features/map/presentation/components/osm_tour_map.dart';
import 'package:kayutangan_heritage/features/map/presentation/views/nearby_recommendation_view.dart';
import 'package:kayutangan_heritage/features/map/presentation/views/tour_map_page.dart';
import 'package:kayutangan_heritage/features/ticket/presentation/components/ticket_widgets.dart';
import 'package:kayutangan_heritage/features/ticket/presentation/views/my_tickets_page.dart';
import 'package:kayutangan_heritage/features/ticket/presentation/views/ticket_page.dart';

import 'helpers/fake_ticket_backend.dart';
import 'helpers/fakes.dart';

void main() {
  setUp(() => AppLanguage.currentLocale.value = 'id');

  // flutter_map menyimpan cache tile lewat path_provider (plugin native).
  late Directory cacheDir;
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  setUp(() {
    cacheDir = Directory.systemTemp.createTempSync('kh_tiles_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProvider, (_) async => cacheDir.path);
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(pathProvider, null);
    try {
      cacheDir.deleteSync(recursive: true);
    } catch (_) {}
  });

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 1));
  }

  group('akses Maps butuh tiket valid hari ini (dari backend)', () {
    Future<AppDependencies> pumpHome(WidgetTester tester, FakeTicketBackend backend) async {
      await tester.binding.setSurfaceSize(const Size(900, 1800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final deps = createApiTestDependencies(httpClient: backend.client);
      addTearDown(deps.dispose);
      await tester.runAsync(() => deps.authViewModel.login(identifier: 'nina@example.com', password: 'rahasia123', languageCode: 'id'));
      await tester.pumpWidget(
        AppScope(
          dependencies: deps,
          child: MaterialApp(home: const HomePage(), onGenerateRoute: AppRouter(sessionStore: deps.sessionStore).onGenerateRoute),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      return deps;
    }

    Future<void> settle(WidgetTester tester) async {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('user baru tanpa tiket: menu Maps TETAP tampil (emoji); dibuka -> Locked State (blur + overlay), peta tidak dimuat', (tester) async {
      final backend = FakeTicketBackend();
      final deps = await pumpHome(tester, backend);
      expect(backend.requests.where((r) => r.url.path == '/api/tiket/cek-akses'), isNotEmpty, reason: 'akses dicek ke server');
      // Menu utama: 4 menu dengan ikon desain awal (bukan emoji), termasuk Maps.
      final nav = tester.widget<BottomNavigationBar>(find.byKey(const Key('nav-utama')));
      expect(nav.items, hasLength(4));
      expect(find.byKey(const Key('nav-peta')), findsOneWidget);
      final nav2 = find.byKey(const Key('nav-utama'));
      expect(find.descendant(of: nav2, matching: find.byType(AppEmoji)), findsNothing);
      for (final icon in [Icons.home, Icons.confirmation_num_outlined, Icons.location_on_outlined, Icons.person_outline]) {
        expect(find.descendant(of: nav2, matching: find.byIcon(icon)), findsOneWidget, reason: '$icon');
      }

      await tester.tap(find.byKey(const Key('nav-peta')));
      await settle(tester);
      expect(deps.homeTab.value, HomeTab.map);
      expect(find.byKey(const Key('peta-terkunci')), findsOneWidget);
      expect(find.byKey(const Key('peta-blur')), findsOneWidget, reason: 'peta terlihat blur di belakang');
      expect(find.text('Buka Fitur Maps'), findsOneWidget);
      expect(find.text('Beli tiket terlebih dahulu untuk membuka fitur Maps dan menjelajahi lokasi wisata.'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
      expect(find.byType(AppEmoji), findsNothing, reason: 'Locked State memakai ikon, bukan emoji');
      // Marker, pencarian, detail & rute tidak tersedia.
      expect(find.byType(TourMapPage), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(backend.requests.where((r) => r.url.path.contains('/routing') || r.url.path.contains('/lokasi/cari')), isEmpty);
      await unmount(tester);
    });

    testWidgets('Locked State: tombol tutup kembali ke halaman sebelumnya; Beli Tiket -> halaman pembelian', (tester) async {
      final backend = FakeTicketBackend();
      final deps = await pumpHome(tester, backend);
      deps.homeTab.value = HomeTab.ticket;
      await settle(tester);
      deps.homeTab.value = HomeTab.map;
      await settle(tester);
      await tester.tap(find.byKey(const Key('btn-tutup-peta-terkunci')));
      await settle(tester);
      expect(deps.homeTab.value, HomeTab.ticket, reason: 'kembali ke tab sebelumnya');

      deps.homeTab.value = HomeTab.home;
      await settle(tester);
      deps.homeTab.value = HomeTab.map; // mis. dari notifikasi / navigasi internal
      await settle(tester);
      await tester.tap(find.byKey(const Key('btn-tutup-peta-terkunci')));
      await settle(tester);
      expect(deps.homeTab.value, HomeTab.home);

      deps.homeTab.value = HomeTab.map;
      await settle(tester);
      await tester.tap(find.byKey(const Key('btn-beli-tiket-peta')));
      await settle(tester);
      expect(deps.homeTab.value, HomeTab.ticket);
      expect(find.byType(TicketPage), findsOneWidget, reason: 'halaman pembelian tidak dikunci');
      await unmount(tester);
    });

    testWidgets('tiket dibayar untuk hari ini -> Maps terbuka', (tester) async {
      final backend = FakeTicketBackend();
      backend.tiket['KH-HARIINI'] = FakeTicketBackend.tiketJson('KH-HARIINI');
      final deps = await pumpHome(tester, backend);
      expect(deps.mapAccessViewModel.granted, isTrue);
      expect(find.byKey(const Key('kartu-buka-peta')), findsOneWidget);
      await tester.tap(find.byKey(const Key('nav-peta')));
      await settle(tester);
      expect(find.byType(TourMapPage), findsOneWidget);
      expect(find.byKey(const Key('peta-terkunci')), findsNothing);
      await unmount(tester);
    });

    testWidgets('tiket sudah check-in (re-entry hari yang sama) -> Maps tetap terbuka', (tester) async {
      final backend = FakeTicketBackend();
      backend.tiket['KH-IN'] = FakeTicketBackend.tiketJson('KH-IN', status: 'CHECKED_IN', checkIn: '2026-12-01T02:00:00.000Z');
      final deps = await pumpHome(tester, backend);
      await tester.tap(find.byKey(const Key('nav-peta')));
      await settle(tester);
      expect(deps.mapAccessViewModel.granted, isTrue);
      expect(find.byType(TourMapPage), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('tiket kedaluwarsa / dibatalkan / tanggal lain -> Locked State (info tanggal berlaku)', (tester) async {
      final backend = FakeTicketBackend();
      backend.tiket['KH-EXP'] = FakeTicketBackend.tiketJson('KH-EXP', tanggal: '2026-11-30', status: 'EXPIRED', qr: false);
      backend.tiket['KH-BATAL'] = FakeTicketBackend.tiketJson('KH-BATAL', status: 'CANCELLED', qr: false);
      backend.tiket['KH-BESOK'] = FakeTicketBackend.tiketJson('KH-BESOK', tanggal: '2026-12-03');
      final deps = await pumpHome(tester, backend);
      deps.homeTab.value = HomeTab.map;
      await settle(tester);
      expect(deps.mapAccessViewModel.granted, isFalse);
      expect(find.byKey(const Key('peta-terkunci')), findsOneWidget);
      expect(find.textContaining('3 Desember 2026'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('galeri foto layar penuh', () {
    const foto = ['https://contoh.test/uploads/a.jpg', 'https://contoh.test/uploads/b.jpg', 'https://contoh.test/uploads/c.jpg'];

    Future<void> openViewer(WidgetTester tester, {int initial = 0}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => PhotoGalleryViewer.open(context, images: foto, initialIndex: initial, title: 'Gereja'),
                  child: const Text('buka'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();
    }

    String penunjuk(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('galeri-penunjuk'))).data!;

    testWidgets('semua foto bisa digeser, ada penunjuk posisi, tombol tutup kembali', (tester) async {
      await openViewer(tester, initial: 1);
      expect(find.byKey(const Key('galeri-layar-penuh')), findsOneWidget);
      expect(penunjuk(tester), '2 / 3');
      await tester.fling(find.byKey(const Key('galeri-pageview')), const Offset(-500, 0), 1500);
      await tester.pumpAndSettle();
      expect(penunjuk(tester), '3 / 3');
      await tester.fling(find.byKey(const Key('galeri-pageview')), const Offset(500, 0), 1500);
      await tester.pumpAndSettle();
      await tester.fling(find.byKey(const Key('galeri-pageview')), const Offset(500, 0), 1500);
      await tester.pumpAndSettle();
      expect(penunjuk(tester), '1 / 3');
      await tester.tap(find.byKey(const Key('btn-tutup-galeri')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('galeri-layar-penuh')), findsNothing);
      expect(find.text('buka'), findsOneWidget);
    });

    testWidgets('double tap memperbesar (geser halaman dinonaktifkan agar foto bisa digeser) & double tap lagi memperkecil', (tester) async {
      await openViewer(tester);
      double skala() =>
          tester.widget<InteractiveViewer>(find.byType(InteractiveViewer).first).transformationController!.value.getMaxScaleOnAxis();
      ScrollPhysics? physics() => tester.widget<PageView>(find.byKey(const Key('galeri-pageview'))).physics;

      final pusat = tester.getCenter(find.byType(InteractiveViewer).first);
      await tester.tapAt(pusat);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(pusat);
      await tester.pumpAndSettle();
      expect(skala(), greaterThan(2));
      expect(physics(), isA<NeverScrollableScrollPhysics>());

      // Saat diperbesar, geser = menggeser foto (halaman tetap).
      await tester.drag(find.byType(InteractiveViewer).first, const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(penunjuk(tester), '1 / 3');

      await tester.tapAt(pusat);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(pusat);
      await tester.pumpAndSettle();
      expect(skala(), closeTo(1, 0.01));
      expect(physics(), isA<PageScrollPhysics>());
    });

    testWidgets('pinch-to-zoom memperbesar foto', (tester) async {
      await openViewer(tester);
      final pusat = tester.getCenter(find.byType(InteractiveViewer).first);
      final a = await tester.startGesture(pusat - const Offset(20, 0), pointer: 1);
      final b = await tester.startGesture(pusat + const Offset(20, 0), pointer: 2);
      for (var i = 1; i <= 10; i++) {
        await a.moveTo(pusat - Offset(20.0 + i * 10, 0));
        await b.moveTo(pusat + Offset(20.0 + i * 10, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await a.up();
      await b.up();
      await tester.pumpAndSettle();
      final skala = tester.widget<InteractiveViewer>(find.byType(InteractiveViewer).first).transformationController!.value.getMaxScaleOnAxis();
      expect(skala, greaterThan(1.5));
    });
  });

  group('chip status Tiket Saya konsisten', () {
    testWidgets('aktif, sudah dipindai, digunakan, kedaluwarsa, dibatalkan & status transaksi: font/ukuran/tebal/tinggi baris sama', (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final backend = FakeTicketBackend();
      backend.tiket['KH-A'] = FakeTicketBackend.tiketJson('KH-A');
      backend.tiket['KH-R'] = FakeTicketBackend.tiketJson('KH-R', status: 'CHECKED_IN', checkIn: '2026-12-01T02:00:00.000Z');
      backend.tiket['KH-U'] = FakeTicketBackend.tiketJson('KH-U', tanggal: '2026-11-20', status: 'CHECKED_IN', qr: false);
      backend.tiket['KH-E'] = FakeTicketBackend.tiketJson('KH-E', tanggal: '2026-11-21', status: 'EXPIRED', qr: false);
      backend.tiket['KH-C'] = FakeTicketBackend.tiketJson('KH-C', status: 'CANCELLED', qr: false);
      final deps = createApiTestDependencies(httpClient: backend.client);
      addTearDown(deps.dispose);
      await tester.runAsync(() => deps.authViewModel.login(identifier: 'nina@example.com', password: 'rahasia123', languageCode: 'id'));
      await tester.runAsync(deps.ticketViewModel.ambilDataTiketSaya);
      final tickets = deps.ticketViewModel.tiketSaya;
      await tester.pumpWidget(
        AppScope(
          dependencies: deps,
          child: MaterialApp(
            home: Scaffold(body: Column(children: [for (final t in tickets) usageBadgeFor(t)])),
          ),
        ),
      );
      final labels = ['AKTIF', 'SUDAH DIPINDAI · RE-ENTRY', 'SUDAH DIGUNAKAN', 'KEDALUWARSA', 'DIBATALKAN'];
      final styles = [
        for (final label in labels) tester.widget<Text>(find.descendant(of: find.byType(TicketUsageBadge), matching: find.text(label))).style!,
      ];
      for (final s in styles) {
        expect(s.fontSize, styles.first.fontSize);
        expect(s.fontWeight, styles.first.fontWeight);
        expect(s.height, styles.first.height);
        expect(s.letterSpacing, styles.first.letterSpacing);
        expect(s.fontFamily, styles.first.fontFamily);
      }
      // Warna tetap membedakan status.
      expect(styles.map((s) => s.color).toSet(), hasLength(labels.length));

      // Tab transaksi memakai chip yang sama.
      await tester.pumpWidget(AppScope(dependencies: deps, child: const MaterialApp(home: MyTicketsPage())));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
      expect(find.byType(TicketUsageBadge), findsWidgets);
      await unmount(tester);
    });
  });

  group('warna kategori peta (mapping terpusat)', () {
    test('deterministik, kategori berbeda = warna berbeda, kategori baru tidak menggeser warna lama', () {
      final a = CategoryColors.assign(['3', '1', '2']);
      final b = CategoryColors.assign(['1', '2', '3']);
      expect(a, b, reason: 'tidak acak / tidak bergantung urutan data');
      expect({a['1'], a['2'], a['3']}, hasLength(3));
      final tambah = CategoryColors.assign(['1', '2', '3', '4']);
      expect([tambah['1'], tambah['2'], tambah['3']], [a['1'], a['2'], a['3']]);
      expect(tambah['4'], isNot(anyOf(a['1'], a['2'], a['3'])));
      final dua12 = CategoryColors.assign([for (var i = 1; i <= 12; i++) '$i']);
      expect(dua12.values.where((c) => c != CategoryColors.uncategorized).toSet(), hasLength(12));
      expect(CategoryColors.uncategorizedKey, CatalogModel.uncategorizedKey);
      expect(CategoryColors.fallback('7'), CategoryColors.fallback('7'));
      // Kontras ikon putih di atas warna marker cukup (luminans rendah).
      for (final c in CategoryColors.palette) {
        expect(c.computeLuminance(), lessThan(0.25), reason: c.toString());
      }
    });

    testWidgets('marker kategori sama = warna sama; berbeda = warna berbeda; filter/legenda memakai warna marker', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final deps = createTestDependencies();
      addTearDown(deps.dispose);
      await tester.pumpWidget(AppScope(dependencies: deps, child: const MaterialApp(home: TourMapPage())));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final markers = tester.widget<OsmTourMap>(find.byType(OsmTourMap)).markers;
      final places = {for (final p in deps.mapViewModel.places) p.id: p};
      final warnaPerKategori = <String, Set<Color>>{};
      for (final m in markers) {
        warnaPerKategori.putIfAbsent(places[m.id]!.categoryKey, () => {}).add(m.color);
      }
      expect(warnaPerKategori.length, greaterThan(1));
      for (final set in warnaPerKategori.values) {
        expect(set, hasLength(1), reason: 'satu kategori satu warna');
      }
      final semua = warnaPerKategori.values.map((s) => s.single).toList();
      expect(semua.toSet(), hasLength(semua.length), reason: 'kategori berbeda warna berbeda');

      final key = warnaPerKategori.keys.first;
      final dot = tester.widget<Container>(find.byKey(Key('warna-kategori-$key')));
      expect((dot.decoration! as BoxDecoration).color, warnaPerKategori[key]!.single);
      await unmount(tester);
    });
  });

  test('Rekomendasi AI: palet HIJAU saja, bervariasi sesuai hierarki, kontras teks cukup', () {
    double kontras(Color a, Color b) {
      final la = a.computeLuminance() + 0.05;
      final lb = b.computeLuminance() + 0.05;
      return la > lb ? la / lb : lb / la;
    }

    // Warna transparan dinilai setelah ditumpuk di atas latar kartu.
    Color diAtas(Color c, Color latar) => Color.alphaBlend(c, latar);
    final palet = [
      RekomendasiColors.tua,
      RekomendasiColors.tuaGelap,
      RekomendasiColors.medium,
      RekomendasiColors.muda,
      RekomendasiColors.garis,
      RekomendasiColors.sangatMuda,
      RekomendasiColors.chipKategori,
      RekomendasiColors.alasanAi,
      RekomendasiColors.teksSekunder,
      diAtas(RekomendasiColors.chipJarak, RekomendasiColors.muda),
      diAtas(RekomendasiColors.alasanData, RekomendasiColors.muda),
    ];
    for (final c in palet) {
      final hue = HSLColor.fromColor(c).hue;
      expect(hue, inInclusiveRange(75, 120), reason: '$c harus hijau (tanpa biru/warna lain)');
    }
    // Hierarki: tua < medium < muda < sangat muda (makin terang).
    final l = [RekomendasiColors.tua, RekomendasiColors.medium, RekomendasiColors.muda, RekomendasiColors.sangatMuda]
        .map((c) => c.computeLuminance())
        .toList();
    for (var i = 1; i < l.length; i++) {
      expect(l[i], greaterThan(l[i - 1]));
    }
    expect(palet.toSet().length, palet.length, reason: 'variasi, tidak monoton');
    expect(kontras(Colors.white, RekomendasiColors.medium), greaterThanOrEqualTo(4.5));
    expect(kontras(RekomendasiColors.tua, RekomendasiColors.chipKategori), greaterThanOrEqualTo(4.5));
    expect(kontras(RekomendasiColors.tua, diAtas(RekomendasiColors.chipJarak, RekomendasiColors.muda)), greaterThanOrEqualTo(4.5));
    expect(kontras(RekomendasiColors.tuaGelap, RekomendasiColors.alasanAi), greaterThanOrEqualTo(4.5));
    expect(kontras(RekomendasiColors.tua, diAtas(RekomendasiColors.alasanData, RekomendasiColors.muda)), greaterThanOrEqualTo(4.5));
    expect(kontras(RekomendasiColors.teksSekunder, RekomendasiColors.sangatMuda), greaterThanOrEqualTo(4.5));
  });
}
