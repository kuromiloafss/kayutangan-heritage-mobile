// Emoji sebagai ikon, tombol aksi tempat yang seragam (Lihat Detail /
// Tampilkan di Maps / Petunjuk Arah) di Rekomendasi AI & detail tempat.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kayutangan_heritage/core/components/app_emoji.dart';
import 'package:kayutangan_heritage/core/components/place_action_buttons.dart';
import 'package:kayutangan_heritage/core/di/app_dependencies.dart';
import 'package:kayutangan_heritage/core/di/app_scope.dart';
import 'package:kayutangan_heritage/core/localization/app_language.dart';
import 'package:kayutangan_heritage/core/routing/app_routes.dart';
import 'package:kayutangan_heritage/features/category/presentation/views/place_detail_page.dart';
import 'package:kayutangan_heritage/features/map/presentation/views/nearby_recommendation_page.dart';
import 'package:kayutangan_heritage/features/map/presentation/views/nearby_recommendation_view.dart';

import 'helpers/fakes.dart';

void main() {
  setUp(() => AppLanguage.currentLocale.value = 'id');

  group('tombol aksi tempat: satu standar desain', () {
    Future<List<String>> pumpBar(WidgetTester tester, double width, {bool mapEnabled = true}) async {
      final ditekan = <String>[];
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              child: PlaceActionBar(actions: {
                PlaceAction.detail: () => ditekan.add('detail'),
                PlaceAction.showOnMap: mapEnabled ? () => ditekan.add('maps') : null,
                PlaceAction.directions: () => ditekan.add('arah'),
              }),
            ),
          ),
        ),
      ));
      return ditekan;
    }

    void cekSeragam(WidgetTester tester) {
      final tombol = find.byType(PlaceActionButton);
      expect(tombol, findsNWidgets(3));
      final tinggi = {for (final e in tombol.evaluate()) tester.getSize(find.byWidget(e.widget)).height};
      expect(tinggi, {PlaceActionButton.height}, reason: 'tinggi sama');
      final teks = [
        for (final label in ['Lihat Detail', 'Tampilkan di Maps', 'Petunjuk Arah']) tester.widget<Text>(find.text(label)).style!,
      ];
      for (final s in teks) {
        expect(s.fontSize, teks.first.fontSize);
        expect(s.fontWeight, teks.first.fontWeight);
        expect(s.height, teks.first.height);
      }
      final bentuk = {
        for (final m in tester.widgetList<Material>(find.descendant(of: tombol, matching: find.byType(Material))))
          ((m.shape! as RoundedRectangleBorder).borderRadius as BorderRadius).topLeft.x,
      };
      expect(bentuk, {PlaceActionButton.radius}, reason: 'radius sama');
      // Ikon (bukan emoji) dengan ukuran sama di setiap tombol.
      expect(find.descendant(of: tombol, matching: find.byType(AppEmoji)), findsNothing);
      final ikon = tester.widgetList<Icon>(find.descendant(of: tombol, matching: find.byType(Icon)));
      expect(ikon.map((e) => e.size).toSet(), hasLength(1));
      expect(ikon.map((e) => e.icon), [Icons.info_outline_rounded, Icons.map_outlined, Icons.directions_rounded]);
    }

    for (final width in [420.0, 300.0, 200.0]) {
      testWidgets('lebar $width: ukuran, radius, teks & emoji seragam; tidak overflow; tiap tombol menjalankan fungsinya', (tester) async {
        final ditekan = await pumpBar(tester, width);
        expect(tester.takeException(), isNull);
        cekSeragam(tester);
        // Tidak ada tombol yang saling bertumpuk.
        final kotak = [for (final k in ['detail', 'showOnMap', 'directions']) tester.getRect(find.byKey(Key('aksi-$k')))];
        for (var i = 0; i < kotak.length; i++) {
          for (var j = i + 1; j < kotak.length; j++) {
            expect(kotak[i].overlaps(kotak[j]), isFalse);
          }
        }
        await tester.tap(find.byKey(const Key('aksi-detail')));
        await tester.tap(find.byKey(const Key('aksi-showOnMap')));
        await tester.tap(find.byKey(const Key('aksi-directions')));
        expect(ditekan, ['detail', 'maps', 'arah']);
      });
    }

    testWidgets('tombol tanpa aksi (mis. tempat tanpa koordinat) nonaktif', (tester) async {
      final ditekan = await pumpBar(tester, 420, mapEnabled: false);
      await tester.tap(find.byKey(const Key('aksi-showOnMap')));
      expect(ditekan, isEmpty);
    });
  });

  group('Rekomendasi AI: tombol membawa data tempat yang benar', () {
    late AppDependencies deps;
    final routes = <RouteSettings>[];

    http.Response ok(Object data) => http.Response(jsonEncode({'success': true, 'message': 'OK', 'data': data}), 200,
        headers: {'content-type': 'application/json; charset=utf-8'});

    Map<String, dynamic> tempat(int id, String nama) => {
      'tempat': {'id': id, 'nama_tempat': nama, 'nama_kategori': 'Kuliner', 'deskripsi': nama, 'latitude': -7.98 - id / 1000, 'longitude': 112.63},
      'jarak_meter': id * 100,
      'jarak_teks': '${id * 100} m',
      'alasan': 'Alasan $nama',
      'alasan_sumber': id == 4 ? 'ai' : 'data',
    };

    Future<HasilAksiRekomendasi?> buka(WidgetTester tester, String aksi, String placeId) async {
      await tester.binding.setSurfaceSize(const Size(400, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      deps = createApiTestDependencies(
        httpClient: MockClient((request) async {
          if (request.url.path.endsWith('/ai/rekomendasi-terdekat')) {
            return ok({'sumber': 'ai', 'pesan': '2 tempat.', 'radius_meter': 1500, 'rekomendasi': [tempat(4, 'Kopi Lonceng'), tempat(5, 'Toko Oen')]});
          }
          return http.Response('{}', 404);
        }),
      );
      addTearDown(deps.dispose);
      routes.clear();
      HasilAksiRekomendasi? hasil;
      await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => hasil = await NearbyRecommendationPage.open(context),
              child: const Text('buka'),
            ),
          ),
          onGenerateRoute: (settings) {
            routes.add(settings);
            return MaterialPageRoute(builder: (_) => const Scaffold(body: Text('halaman detail')));
          },
        ),
      ));
      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('btn-cari-rekomendasi')));
      await tester.pumpAndSettle();
      final kartu = find.byKey(ValueKey('rekomendasi-$placeId'));
      expect(kartu, findsOneWidget);
      final tombol = find.descendant(of: kartu, matching: find.byKey(Key('aksi-$aksi')));
      await tester.ensureVisible(tombol);
      await tester.tap(tombol);
      await tester.pumpAndSettle();
      return hasil;
    }

    testWidgets('Lihat Detail -> halaman detail tempat yang dipilih', (tester) async {
      await buka(tester, 'detail', '5');
      expect(routes.single.name, AppRoutes.placeDetail);
      expect((routes.single.arguments! as PlaceDetailArgs).placeId, '5');
    });

    testWidgets('Tampilkan di Maps -> kembali ke peta dengan tempat yang dipilih (tanpa rute)', (tester) async {
      final hasil = await buka(tester, 'showOnMap', '5');
      expect(hasil?.aksi, AksiRekomendasi.tampilkanDiPeta);
      expect(hasil?.place.id, '5');
    });

    testWidgets('Petunjuk Arah -> rute ke tempat yang dipilih', (tester) async {
      final hasil = await buka(tester, 'directions', '4');
      expect(hasil?.aksi, AksiRekomendasi.petunjukArah);
      expect(hasil?.place.id, '4');
    });

    testWidgets('kartu: emoji hanya kategori, ikon untuk jarak/alasan, tombol seragam di semua kartu', (tester) async {
      await buka(tester, 'detail', '4');
      Navigator.of(tester.element(find.text('halaman detail'))).pop();
      await tester.pumpAndSettle();
      for (final id in ['4', '5']) {
        final kartu = find.byKey(ValueKey('rekomendasi-$id'));
        expect(find.descendant(of: kartu, matching: find.byType(PlaceActionButton)), findsNWidgets(3));
        // Emoji HANYA untuk kategori tempat (Kuliner -> 🍽️); lainnya ikon.
        final emoji = tester.widgetList<AppEmoji>(find.descendant(of: kartu, matching: find.byType(AppEmoji))).map((e) => e.emoji);
        expect(emoji, ['🍽️']);
        expect(find.descendant(of: kartu, matching: find.byIcon(Icons.near_me_outlined)), findsOneWidget);
      }
      final ukuran = {
        for (final e in find.byType(PlaceActionButton).evaluate()) tester.getSize(find.byWidget(e.widget)),
      };
      expect(ukuran.map((s) => s.height).toSet(), {PlaceActionButton.height});
      expect(find.descendant(of: find.byKey(const ValueKey('rekomendasi-4')), matching: find.byIcon(Icons.auto_awesome)), findsOneWidget,
          reason: 'alasan AI memakai ikon desain awal');
    });
  });

  group('detail tempat: tombol sama & membuka Maps dengan data yang benar', () {
    late Directory cacheDir;
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    setUp(() {
      cacheDir = Directory.systemTemp.createTempSync('kh_tiles_');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(pathProvider, (_) async => cacheDir.path);
    });
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(pathProvider, null);
      try {
        cacheDir.deleteSync(recursive: true);
      } catch (_) {}
    });

    for (final denganRute in [false, true]) {
      testWidgets(denganRute ? 'Petunjuk Arah -> tab Maps + rute ke tempat ini' : 'Tampilkan di Maps -> tab Maps + tempat ini dipilih tanpa rute', (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 2600));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final deps = createTestDependencies();
        addTearDown(deps.dispose);
        await deps.mapViewModel.ambilDataPeta();
        final place = deps.mapViewModel.places.firstWhere((p) => p.latitude != null);
        await tester.pumpWidget(AppScope(
          dependencies: deps,
          child: MaterialApp(home: PlaceDetailPage(args: PlaceDetailArgs(placeId: place.id))),
        ));
        await tester.pumpAndSettle();
        expect(find.byType(PlaceActionButton), findsNWidgets(2));
        final tombol = find.byKey(Key(denganRute ? 'aksi-directions' : 'aksi-showOnMap'));
        await tester.ensureVisible(tombol);
        await tester.tap(tombol);
        await tester.pump();
        expect(deps.homeTab.value, HomeTab.map);
        expect(deps.mapViewModel.selectedPlace?.id, place.id);
        expect(deps.mapViewModel.hasActiveRoute, denganRute);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(minutes: 1));
      });
    }
  });
}
