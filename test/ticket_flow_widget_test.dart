// Alur UI tiket (widget): jam pembelian dari server, detail sebelum bayar
// (tanpa foto profil), pilih metode pembayaran, menunggu verifikasi server, bukti
// pembelian + QR, Tiket Saya (aktif/kedaluwarsa tanpa QR, riwayat transaksi).
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kayutangan_heritage/core/components/app_button.dart';
import 'package:kayutangan_heritage/core/components/app_emoji.dart';
import 'package:kayutangan_heritage/core/components/app_network_image.dart';
import 'package:kayutangan_heritage/core/di/app_dependencies.dart';
import 'package:kayutangan_heritage/core/di/app_scope.dart';
import 'package:kayutangan_heritage/core/localization/app_language.dart';
import 'package:kayutangan_heritage/core/routing/app_router.dart';
import 'package:kayutangan_heritage/core/utils/formatters.dart';
import 'package:kayutangan_heritage/features/ticket/presentation/views/my_tickets_page.dart';
import 'package:kayutangan_heritage/features/ticket/presentation/views/order_summary_page.dart';
import 'package:kayutangan_heritage/features/ticket/presentation/views/payment_method_page.dart';
import 'package:kayutangan_heritage/features/ticket/presentation/views/payment_page.dart';
import 'package:kayutangan_heritage/features/ticket/presentation/views/payment_success_page.dart';
import 'package:kayutangan_heritage/features/ticket/presentation/views/ticket_detail_page.dart';
import 'package:kayutangan_heritage/features/ticket/presentation/views/ticket_page.dart';

import 'helpers/fake_ticket_backend.dart';
import 'helpers/fakes.dart';

void main() {
  setUp(() {
    AppLanguage.currentLocale.value = 'id';
    PaymentPage.pollInterval = const Duration(hours: 1); // polling manual di test
  });

  Future<AppDependencies> pump(WidgetTester tester, FakeTicketBackend backend, Widget home, {FakeLinkService? links}) async {
    await tester.binding.setSurfaceSize(const Size(900, 2200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final deps = createApiTestDependencies(httpClient: backend.client, links: links);
    addTearDown(deps.dispose);
    await tester.runAsync(() => deps.authViewModel.login(identifier: 'nina@example.com', password: 'rahasia123', languageCode: 'id'));
    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(home: home, onGenerateRoute: AppRouter(sessionStore: deps.sessionStore).onGenerateRoute),
      ),
    );
    await tester.pumpAndSettle();
    return deps;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 4));
  }

  testWidgets('pembelian 24 jam: setelah jam kunjungan hari ini berakhir tombol TETAP aktif, default besok, jam kunjungan sesuai hari', (tester) async {
    final backend = FakeTicketBackend(kunjunganHariIniBerakhir: true);
    await pump(tester, backend, const TicketPage());
    expect(find.byKey(const Key('purchase-closed')), findsNothing);
    expect(find.textContaining('Pembelian tiket tersedia 24 jam'), findsOneWidget);
    expect(find.byKey(const Key('kunjungan-hari-ini-berakhir')), findsOneWidget);
    expect(find.text('2 Desember 2026'), findsOneWidget); // default = besok (server)
    expect(tester.widget<Text>(find.byKey(const Key('jam-kunjungan-terpilih'))).data, 'Rabu, 2 Desember 2026 · 07.00–19.30 WIB');
    expect(find.textContaining('jam pembelian'), findsNothing);
    expect(find.textContaining('Pembelian dibuka hingga'), findsNothing);
    final button = tester.widget<AppButton>(find.ancestor(of: find.text('Lanjutkan pembayaran'), matching: find.byType(AppButton)));
    expect(button.onPressed, isNotNull);
    await unmount(tester);
  });

  testWidgets('ganti tanggal kunjungan weekday -> Sabtu -> Minggu: info jam kunjungan ikut berubah', (tester) async {
    final backend = FakeTicketBackend();
    await pump(tester, backend, const TicketPage());
    String jam() => tester.widget<Text>(find.byKey(const Key('jam-kunjungan-terpilih'))).data!;
    expect(jam(), 'Selasa, 1 Desember 2026 · 07.00–19.30 WIB');
    for (final (hari, harapan) in [('5', 'Sabtu, 5 Desember 2026 · 07.00–22.00 WIB'), ('6', 'Minggu, 6 Desember 2026 · 07.00–22.00 WIB'), ('3', 'Kamis, 3 Desember 2026 · 07.00–19.30 WIB')]) {
      await tester.tap(find.text(jam().split(' · ').first.split(', ').last)); // field tanggal
      await tester.pumpAndSettle();
      await tester.tap(find.text(hari));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(jam(), harapan);
    }
    await unmount(tester);
  });

  testWidgets('kategori Lokal/Turis otomatis dari akun: tanpa tombol pilihan; estimasi mengikuti klasifikasi', (tester) async {
    for (final (jenis, label, harga) in [('TURIS', 'Turis', 15000), ('LOKAL', 'Pengunjung Lokal', 5000)]) {
      final backend = FakeTicketBackend(jenisPengguna: jenis);
      await pump(tester, backend, const TicketPage());
      final panel = find.byKey(const Key('kategori-otomatis'));
      expect(panel, findsOneWidget);
      expect(find.descendant(of: panel, matching: find.text(label)), findsOneWidget, reason: jenis);
      // Tidak ada tombol/pilihan manual Lokal/Turis.
      expect(find.descendant(of: panel, matching: find.byWidgetPredicate((w) => w is InkWell || w is ButtonStyleButton)), findsNothing);
      expect(find.text('Lokal'), findsNothing);
      // Tanpa penjelasan aturan klasifikasi berdasarkan kode negara.
      expect(find.textContaining('+62'), findsNothing);
      expect(find.textContaining('kode negara'), findsNothing);
      expect(find.text(Formatters.currency(harga)), findsOneWidget, reason: 'estimasi $jenis');
      // Kategori tidak dikirim ke server saat membeli.
      await tester.tap(find.text('Pilih waktu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjutkan pembayaran'));
      await settle(tester);
      final beli = backend.requests.lastWhere((r) => r.url.path.endsWith('/tiket/beli'));
      expect((jsonDecode(beli.body) as Map).containsKey('kategori_pengunjung'), isFalse);
      expect(backend.pesanan.values.single['kategori_pengunjung'], jenis == 'LOKAL' ? 'Lokal' : 'Turis');
      await unmount(tester);
    }
  });

  testWidgets('alur lengkap: detail sebelum bayar → metode pembayaran → menunggu → bukti pembelian + QR', (tester) async {
    final backend = FakeTicketBackend(jenisPengguna: 'LOKAL');
    final links = FakeLinkService();
    await pump(tester, backend, const TicketPage(), links: links);

    expect(find.byKey(const Key('purchase-open')), findsOneWidget);
    expect(find.text('1 Desember 2026'), findsOneWidget); // tanggal default dari server
    // Pilih jam kunjungan.
    await tester.tap(find.text('Pilih waktu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjutkan pembayaran'));
    await settle(tester);

    // Detail pembelian (sebelum pembayaran), tanpa foto profil.
    expect(find.byType(OrderSummaryPage), findsOneWidget);
    final kode = backend.pesanan.keys.single;
    expect(find.text(kode), findsOneWidget);
    for (final label in ['Kode Order', 'Tanggal Kunjungan', 'Jam Kunjungan', 'Jenis Tiket', 'Total Pembayaran', 'Batas Waktu Pembayaran', 'Status Pembayaran']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    // 1 tiket per tanggal: ringkasan tanpa jumlah, harga satuan, subtotal.
    for (final label in ['Jumlah Tiket', 'Harga Satuan', 'Subtotal']) {
      expect(find.text(label), findsNothing, reason: label);
    }
    expect(find.text('Tiket Masuk · Pengunjung Lokal'), findsOneWidget, reason: 'kategori dari klasifikasi akun (+62 = LOKAL), bukan pilihan');
    expect(find.text('Selasa · 07.00–19.30 WIB'), findsOneWidget, reason: 'jam kunjungan sesuai hari tanggal kunjungan');
    expect(find.text('Menunggu Pembayaran'), findsOneWidget);
    expect(find.byType(AppNetworkImage), findsNothing, reason: 'tidak ada foto profil di ringkasan');
    expect(links.opened, isEmpty, reason: 'belum diarahkan ke pembayaran');

    // Pilih metode pembayaran → transaksi payment gateway dibuat server → halaman payment gateway dibuka.
    await tester.tap(find.byKey(const Key('btn-pilih-metode')));
    await settle(tester);
    expect(find.byType(PaymentMethodPage), findsOneWidget);
    expect(find.text('BCA Virtual Account'), findsOneWidget);
    // Logo resmi metode pembayaran (bukan emoji / ikon generik).
    for (final (kode, aset) in [('qris', 'images/payment/qris.png'), ('bca_va', 'images/payment/bca.png'), ('gopay', 'images/payment/gopay.png')]) {
      final logo = find.descendant(of: find.byKey(Key('logo-$kode')), matching: find.byType(Image));
      expect((tester.widget<Image>(logo).image as AssetImage).assetName, aset);
    }
    expect(find.byType(AppEmoji), findsNothing);
    await tester.tap(find.byKey(const Key('metode-qris')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('btn-bayar')));
    await settle(tester);
    // QRIS ditampilkan langsung di aplikasi (QR dari gateway), nominal = total server.
    expect(links.opened, isEmpty);
    expect(find.byType(PaymentPage), findsOneWidget);
    expect(find.text('Menunggu Pembayaran'), findsOneWidget);
    expect(find.byKey(const Key('qr-pembayaran')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('nominal-instruksi'))).data, Formatters.currency(5000));
    expect(find.byKey(const Key('btn-buka-pembayaran')), findsNothing);
    // Mode sandbox: simulator resmi gateway untuk menyelesaikan pembayaran uji.
    expect(find.byKey(const Key('catatan-sandbox')), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn-buka-simulator')));
    await settle(tester);
    expect(links.opened.single, 'https://simulator.sandbox.midtrans.com/v2/qris/index');

    // Belum dibayar: tetap menunggu (redirect/klik tidak dianggap bukti bayar).
    await tester.tap(find.byKey(const Key('btn-cek-status')));
    await settle(tester);
    expect(find.byType(PaymentPage), findsOneWidget);
    expect(find.byType(PaymentSuccessPage), findsNothing);

    // Server menerima notifikasi payment gateway terverifikasi → tiket terbit.
    backend.konfirmasiGateway(kode);
    await tester.tap(find.byKey(const Key('btn-cek-status')));
    await settle(tester);
    expect(find.byType(PaymentSuccessPage), findsOneWidget);
    expect(find.byKey(const Key('bukti-pembelian')), findsOneWidget);
    // Struk memakai ikon desain awal, tanpa emoji.
    expect(find.byType(AppEmoji), findsNothing);
    for (final icon in [Icons.receipt_long_outlined, Icons.confirmation_num_outlined, Icons.calendar_today_outlined, Icons.verified_outlined, Icons.payments_outlined]) {
      expect(find.descendant(of: find.byKey(const Key('bukti-pembelian')), matching: find.byIcon(icon)), findsOneWidget, reason: '$icon');
    }
    expect(find.byKey(const Key('ticket-qr')), findsOneWidget);
    for (final label in ['Nomor Transaksi', 'Kode Tiket', 'Nama Pemesan', 'Tanggal Kunjungan', 'Jam Kunjungan', 'Jenis Tiket', 'Total Pembayaran', 'Metode Pembayaran', 'Waktu Pembayaran', 'Status Pembayaran']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text(kode), findsOneWidget);
    expect(find.text('QRIS'), findsOneWidget);
    expect(find.text('Berhasil'), findsOneWidget);
    expect(find.byKey(const Key('btn-lihat-tiket')), findsOneWidget);
    expect(find.byKey(const Key('btn-buka-maps')), findsOneWidget);

    // Lihat tiket → detail dengan QR.
    await tester.tap(find.byKey(const Key('btn-lihat-tiket')));
    await settle(tester);
    expect(find.byType(TicketDetailPage), findsOneWidget);
    expect(find.byKey(const Key('ticket-qr')), findsOneWidget);
    expect(find.text('AKTIF'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('pembayaran gagal → pesan & ganti metode; payment gateway belum dikonfigurasi → pesan server', (tester) async {
    final backend = FakeTicketBackend();
    await pump(tester, backend, const SizedBox());
    final deps = AppScope.of(tester.element(find.byType(SizedBox).first));
    final order = (await tester.runAsync(() => deps.ticketViewModel.buatPesanan(
          visitorName: 'Nina',
          visitDate: DateTime(2026, 12, 1),
          visitTime: '09:30',
        )))!;
    final bayar = (await tester.runAsync(() => deps.ticketViewModel.mulaiPembayaran(order, 'qris')))!;
    backend.konfirmasiGateway(order.code, status: 'FAILED');
    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(home: PaymentPage(order: bayar), onGenerateRoute: AppRouter(sessionStore: deps.sessionStore).onGenerateRoute),
      ),
    );
    await tester.tap(find.byKey(const Key('btn-cek-status')));
    await settle(tester);
    expect(find.text('Pembayaran Gagal'), findsOneWidget);
    expect(find.byKey(const Key('btn-buka-pembayaran')), findsNothing);
    await tester.tap(find.text('Ganti Metode Pembayaran'));
    await settle(tester);
    expect(find.byType(PaymentMethodPage), findsOneWidget);
    expect(find.textContaining('Pembayaran sebelumnya gagal'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6)); // tunggu snackbar sebelumnya hilang
    await tester.pumpAndSettle();

    backend.pembayaranTersedia = false;
    await tester.tap(find.byKey(const Key('metode-bca_va')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('btn-bayar')));
    await settle(tester);
    expect(find.text('Pembayaran Midtrans belum dikonfigurasi di server.'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('Tiket Saya: aktif tampil QR; kedaluwarsa EXPIRED tanpa QR; riwayat & bukti tetap ada', (tester) async {
    final backend = FakeTicketBackend();
    backend.tiket['KH-AKTIF'] = FakeTicketBackend.tiketJson('KH-AKTIF', kodePesanan: 'KHO-261201-AAAAAAAA');
    backend.tiket['KH-LAMA'] = FakeTicketBackend.tiketJson('KH-LAMA', kodePesanan: 'KHO-261120-BBBBBBBB', tanggal: '2026-11-20', status: 'EXPIRED', qr: false);
    backend.pesanan['KHO-261120-BBBBBBBB'] = {
      'kode_pesanan': 'KHO-261120-BBBBBBBB',
      'nama_pemesan': 'Nina',
      'tanggal_kunjungan': '2026-11-20',
      'waktu_kunjungan': '09:30',
      'kategori_pengunjung': 'Turis',
      'jumlah_tiket': 2,
      'harga_satuan': 15000,
      'subtotal': 30000,
      'biaya_tambahan': 0,
      'total': 30000,
      'status': 'DIBAYAR',
      'pesan_status': 'Pembayaran berhasil diverifikasi. Tiket sudah terbit.',
      'batas_bayar': '2026-11-19T03:10:00.000Z',
      'dibayar_pada': '2026-11-19T03:05:00.000Z',
      'created_at': '2026-11-19T03:00:00.000Z',
      'kode_tiket': 'KH-LAMA',
      'pembayaran': {'invoice_number': 'KHO-261120-BBBBBBBB-P1', 'metode': 'qris', 'metode_label': 'QRIS', 'status': 'SUCCESS', 'payment_url': null},
      'sumber': 'online',
    };
    await pump(tester, backend, const MyTicketsPage());

    expect(find.byKey(const Key('tiket-KH-AKTIF')), findsOneWidget);
    expect(find.byKey(const Key('ticket-qr')), findsOneWidget);

    await tester.tap(find.byKey(const Key('tab-kedaluwarsa')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tiket-KH-LAMA')), findsOneWidget);
    expect(find.text('KEDALUWARSA'), findsOneWidget);
    expect(find.byKey(const Key('ticket-qr')), findsNothing, reason: 'QR lama tidak ditampilkan');

    await tester.tap(find.byKey(const Key('tiket-KH-LAMA')));
    await settle(tester);
    expect(find.byType(TicketDetailPage), findsOneWidget);
    expect(find.byKey(const Key('qr-tidak-tersedia')), findsOneWidget);
    expect(find.byKey(const Key('ticket-qr')), findsNothing);
    await tester.tap(find.byKey(const Key('btn-bukti-pembelian')));
    await settle(tester);
    expect(find.byType(PaymentSuccessPage), findsOneWidget);
    expect(find.byKey(const Key('bukti-pembelian')), findsOneWidget);
    expect(find.text('KHO-261120-BBBBBBBB'), findsOneWidget);
    expect(find.byKey(const Key('ticket-qr')), findsNothing, reason: 'tiket kedaluwarsa: bukti saja, tanpa QR');

    Navigator.of(tester.element(find.byType(PaymentSuccessPage))).popUntil((r) => r.isFirst);
    await settle(tester);
    await tester.tap(find.byKey(const Key('tab-transaksi')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('transaksi-KHO-261120-BBBBBBBB')), findsOneWidget);
    await unmount(tester);
  });
}
