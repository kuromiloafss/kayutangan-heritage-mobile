// Aturan ikon: emoji HANYA untuk kategori tempat; logo resmi metode
// pembayaran; ikon kategori dari backend (pilihan admin) + fallback.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kayutangan_heritage/core/components/app_emoji.dart';
import 'package:kayutangan_heritage/features/category/data/models/catalog_model.dart';
import 'package:kayutangan_heritage/features/category/domain/kategori_icon.dart';
import 'package:kayutangan_heritage/features/home/presentation/components/category_grid.dart';
import 'package:kayutangan_heritage/features/home/presentation/components/category_tile.dart';
import 'package:kayutangan_heritage/features/map/presentation/components/place_icons.dart';
import 'package:kayutangan_heritage/features/ticket/presentation/components/payment_method_logo.dart';

void main() {
  group('emoji hanya untuk kategori tempat', () {
    // File yang boleh memakai emoji: definisi & tampilan KATEGORI tempat.
    const boleh = {
      'lib/core/components/app_emoji.dart',
      'lib/features/category/domain/kategori_icon.dart',
      'lib/features/category/data/mock/category_mock_data.dart',
      'lib/features/category/data/repositories/category_repository_api.dart', // kategori "Populer"
      'lib/features/category/data/models/catalog_model.dart',
      'lib/features/home/presentation/components/category_tile.dart',
      'lib/features/map/presentation/components/map_search_bar.dart', // filter kategori
      'lib/features/map/presentation/components/osm_tour_map.dart', // marker kategori
      'lib/features/map/presentation/components/selected_place_card.dart', // chip kategori
      'lib/features/map/presentation/views/nearby_recommendation_view.dart', // chip kategori
      'lib/features/map/presentation/components/place_icons.dart',
    };
    // ★ (rating) adalah simbol teks desain awal, bukan emoji.
    final emoji = RegExp(r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{2604}\u{2606}-\u{26FF}\u{2700}-\u{27BF}]', unicode: true);

    test('tidak ada emoji / AppEmoji di luar konteks kategori (navigasi, tiket, struk, tombol, status, Maps, AI)', () {
      final pelanggaran = <String>[];
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
        final path = f.path.replaceAll('\\', '/');
        if (boleh.contains(path)) continue;
        final lines = f.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final l = lines[i];
          if (l.trimLeft().startsWith('//') || l.trimLeft().startsWith('///')) continue;
          if (emoji.hasMatch(l) || l.contains('AppEmoji(')) pelanggaran.add('$path:${i + 1}: ${l.trim()}');
        }
      }
      expect(pelanggaran, isEmpty, reason: pelanggaran.join('\n'));
    });

    test('di file kategori, AppEmoji hanya dipakai untuk emoji kategori', () {
      for (final path in [
        'lib/features/map/presentation/components/selected_place_card.dart',
        'lib/features/map/presentation/views/nearby_recommendation_view.dart',
      ]) {
        final pemakaian = RegExp(r'AppEmoji\(([^,]+),').allMatches(File(path).readAsStringSync()).map((m) => m.group(1)!.trim());
        expect(pemakaian.every((arg) => arg.contains('PlaceIcons.emoji') || arg.contains('KategoriIcon')), isTrue, reason: '$path: $pemakaian');
      }
    });
  });

  group('ikon kategori (pilihan admin dari backend) + fallback', () {
    test('emoji dari backend dipakai apa adanya', () {
      for (final e in ['🚻', '🕌', '🍽️', '🅿️', '🏛️', 'ℹ️', '🏥']) {
        expect(KategoriIcon.resolve(e, namaKategori: 'Apa saja'), e);
      }
      final k = CatalogModel.kategori({'id': 9, 'nama_kategori': 'Toilet Umum', 'icon_kategori': '🚻'});
      expect(k.emoji, '🚻');
    });

    test('kategori lama tanpa ikon / ikon tidak dikenali -> ikon sesuai nama, terakhir 📍', () {
      expect(KategoriIcon.resolve(null, namaKategori: 'Toilet'), '🚻');
      expect(KategoriIcon.resolve('', namaKategori: 'Masjid Jami'), '🕌');
      expect(KategoriIcon.resolve('fa-utensils', namaKategori: 'Kuliner'), '🍽️');
      expect(KategoriIcon.resolve('icon_cafe', namaKategori: 'Kafe & Kopi'), '☕');
      expect(KategoriIcon.resolve(null, namaKategori: 'Parkir Motor'), '🅿️');
      expect(KategoriIcon.resolve(null, namaKategori: 'Taman Kota'), '🌳');
      expect(KategoriIcon.resolve(null, namaKategori: 'Kategori Misterius'), KategoriIcon.fallback);
      expect(CatalogModel.kategori({'id': 1, 'nama_kategori': 'Museum Kota', 'icon_kategori': null}).emoji, '🖼️');
    });

    test('daftar pilihan mencakup minimal kategori yang diminta & emoji unik', () {
      final emoji = KategoriIcon.pilihan.map((p) => p.$1).toList();
      expect(emoji.length, greaterThanOrEqualTo(16));
      expect(emoji.toSet(), hasLength(emoji.length));
      expect(emoji, containsAll(['🍽️', '☕', '🚻', '🕌', '🅿️', '🏛️', '🖼️', '🌳', '📷', '🛍️', '🏨', '🚌', 'ℹ️', '🏥', '🏢', '📍']));
    });
  });

  group('kartu Kategori Jelajah: emoji dari data backend', () {
    testWidgets('emoji di tengah atas kartu, nama tepat di bawah; ikut data admin; fallback; tanpa ikon hitam', (tester) async {
      final kategori = [
        CatalogModel.kategori({'id': 2, 'nama_kategori': 'Cafe', 'icon_kategori': '☕'}), // ☕ tanpa FE0F (data DB nyata)
        CatalogModel.kategori({'id': 7, 'nama_kategori': 'Toilet', 'icon_kategori': '\u{1F6BB}'}), // ditambah admin
        CatalogModel.kategori({'id': 8, 'nama_kategori': 'Wahana', 'icon_kategori': '\u{1F3A1}'}), // emoji di luar daftar -> tetap dipakai
        CatalogModel.kategori({'id': 9, 'nama_kategori': 'Taman Kota', 'icon_kategori': null}), // belum punya emoji
      ];
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: CategoryGrid(categories: kategori, onCategoryTap: (_) {}, onSeeAllTap: () {}),
        ),
      ));
      String emojiOf(String id) => tester.widget<AppEmoji>(find.byKey(Key('emoji-kategori-$id'))).emoji;
      expect(emojiOf('2'), '☕\u{FE0F}', reason: 'dipaksa tampil berwarna (bukan simbol hitam)');
      expect(emojiOf('7'), '\u{1F6BB}');
      expect(emojiOf('8'), '\u{1F3A1}', reason: 'mengikuti data backend, bukan hardcode nama');
      expect(emojiOf('9'), '\u{1F333}', reason: 'fallback sesuai nama bila belum ada emoji');
      // Tidak ada ikon Material di kartu kategori.
      expect(find.descendant(of: find.byType(CategoryTile), matching: find.byType(Icon)), findsNothing);
      // Emoji terpusat secara horizontal & berada di atas nama kategori.
      for (final (id, nama) in [('2', 'Cafe'), ('7', 'Toilet')]) {
        final kartu = tester.getRect(find.ancestor(of: find.byKey(Key('emoji-kategori-$id')), matching: find.byType(CategoryTile)));
        final emoji = tester.getRect(find.byKey(Key('emoji-kategori-$id')));
        final label = tester.getRect(find.text(nama));
        expect((emoji.center.dx - kartu.center.dx).abs(), lessThan(1));
        expect(emoji.bottom, lessThanOrEqualTo(label.top));
        expect(emoji.height, greaterThanOrEqualTo(30), reason: 'cukup besar');
      }
      expect(tester.takeException(), isNull);
    });
  });

  group('emoji kategori konsisten Beranda & Maps (satu mekanisme, data backend)', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    test('emoji tempat (marker/kartu/rekomendasi) = icon_kategori dari backend; fallback bila kosong', () {
      final p = CatalogModel.place({
        'id': 1, 'nama_tempat': 'Masjid Agung', 'kategori_id': 5, 'nama_kategori': 'Masjid', 'icon_kategori': '\u{1F54C}', 'deskripsi': '',
      }, (u) => u);
      expect(PlaceIcons.emoji(p), '\u{1F54C}');
      final baru = CatalogModel.place({
        'id': 2, 'nama_tempat': 'Wahana', 'kategori_id': 9, 'nama_kategori': 'Wahana', 'icon_kategori': '\u{1F3A1}', 'deskripsi': '',
      }, (u) => u);
      expect(PlaceIcons.emoji(baru), '\u{1F3A1}', reason: 'kategori baru dari admin');
      final lama = CatalogModel.place({'id': 3, 'nama_tempat': 'X', 'kategori_id': 4, 'nama_kategori': 'Toilet', 'deskripsi': ''}, (u) => u);
      expect(PlaceIcons.emoji(lama), '\u{1F6BB}', reason: 'fallback');
    });

    test('semua pilihan ikon admin + emoji kategori lama punya gambar emoji berwarna yang terdaftar', () async {
      final semua = [...KategoriIcon.pilihan.map((p) => p.$1), '☕', '\u{1F4F8}', '\u{1F374}', '\u{1F35C}', '\u{1F31F}'];
      for (final e in semua) {
        final asset = AppEmoji.assetFor(e);
        expect(asset, isNotNull, reason: e);
        final data = await rootBundle.load(asset!);
        expect(data.buffer.asUint8List(0, 4), [0x89, 0x50, 0x4E, 0x47], reason: asset);
      }
      // Variation selector tidak memengaruhi aset (☕ == ☕️).
      expect(AppEmoji.assetFor('☕\u{FE0F}'), AppEmoji.assetFor('☕'));
    });

    testWidgets('AppEmoji menggambar emoji sebagai gambar berwarna (bukan teks/simbol hitam)', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Center(child: AppEmoji('☕', size: 34))));
      final img = tester.widget<Image>(find.byType(Image));
      expect((img.image as AssetImage).assetName, 'images/emoji/2615.png');
      expect(tester.getSize(find.byType(AppEmoji)), const Size(34, 34));
    });
  });

  group('logo resmi metode pembayaran', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    test('setiap metode default punya aset logo yang terdaftar & bisa dimuat (PNG valid)', () async {
      const metode = ['other_qris', 'qris', 'gopay', 'shopeepay', 'bca_va', 'bni_va', 'bri_va', 'permata_va', 'echannel', 'cimb_va'];
      for (final kode in metode) {
        final asset = PaymentMethodLogo.assetFor(kode);
        expect(asset, isNotNull, reason: kode);
        final data = await rootBundle.load(asset!);
        final bytes = data.buffer.asUint8List(0, 8);
        expect(bytes, [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A], reason: '$asset harus PNG');
      }
      expect(PaymentMethodLogo.assetFor('qris'), 'images/payment/qris.png');
      expect(PaymentMethodLogo.assetFor('gopay'), 'images/payment/gopay.png');
      expect(PaymentMethodLogo.assetFor('shopeepay'), 'images/payment/shopeepay.png');
    });

    testWidgets('logo tampil dengan kotak seragam & BoxFit.contain (tidak terdistorsi)', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: Column(children: [
            PaymentMethodLogo(methodCode: 'other_qris', group: 'QRIS'),
            PaymentMethodLogo(methodCode: 'gopay', group: 'E-Wallet'),
            PaymentMethodLogo(methodCode: 'shopeepay', group: 'E-Wallet'),
            PaymentMethodLogo(methodCode: 'bca_va', group: 'Virtual Account'),
          ]),
        ),
      ));
      await tester.pumpAndSettle();
      final images = tester.widgetList<Image>(find.byType(Image)).toList();
      expect(images, hasLength(4));
      expect(images.map((i) => (i.image as AssetImage).assetName), [
        'images/payment/qris.png',
        'images/payment/gopay.png',
        'images/payment/shopeepay.png',
        'images/payment/bca.png',
      ]);
      expect(images.every((i) => i.fit == BoxFit.contain), isTrue);
      for (final kode in ['other_qris', 'gopay', 'shopeepay', 'bca_va']) {
        expect(tester.getSize(find.byKey(Key('logo-$kode'))), const Size(PaymentMethodLogo.width, PaymentMethodLogo.height));
      }
      expect(find.text('🔳'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
