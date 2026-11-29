// Use case, repository API & ViewModel tiket terhadap backend tiruan yang
// mengikuti kontrak backend-utama (pesanan -> payment gateway -> tiket otomatis).
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kayutangan_heritage/features/ticket/data/models/ticket_model.dart';
import 'package:kayutangan_heritage/features/ticket/domain/usecases/cek_akses_peta.dart';
import 'package:kayutangan_heritage/features/map/presentation/viewmodels/map_access_view_model.dart';
import 'package:kayutangan_heritage/core/network/api_client.dart';
import 'package:kayutangan_heritage/features/auth/domain/usecases/ambil_pengguna_aktif.dart';
import 'package:kayutangan_heritage/features/ticket/data/datasources/ticket_remote_datasource.dart';
import 'package:kayutangan_heritage/features/ticket/data/repositories/ticket_repository_api.dart';
import 'package:kayutangan_heritage/features/ticket/domain/entities/order.dart';
import 'package:kayutangan_heritage/features/ticket/domain/entities/ticket.dart';
import 'package:kayutangan_heritage/features/ticket/domain/usecases/ambil_info_pembelian.dart';
import 'package:kayutangan_heritage/features/ticket/domain/usecases/ambil_riwayat_transaksi.dart';
import 'package:kayutangan_heritage/features/ticket/domain/usecases/ambil_tiket.dart';
import 'package:kayutangan_heritage/features/ticket/domain/usecases/ambil_tiket_saya.dart';
import 'package:kayutangan_heritage/features/ticket/domain/usecases/batalkan_pesanan.dart';
import 'package:kayutangan_heritage/features/ticket/domain/usecases/buat_pesanan.dart';
import 'package:kayutangan_heritage/features/ticket/domain/usecases/cek_status_pesanan.dart';
import 'package:kayutangan_heritage/features/ticket/domain/usecases/hitung_total.dart';
import 'package:kayutangan_heritage/features/ticket/domain/usecases/mulai_pembayaran.dart';
import 'package:kayutangan_heritage/features/ticket/presentation/viewmodels/ticket_view_model.dart';
import 'package:kayutangan_heritage/features/auth/data/session/session_store.dart';

import 'helpers/fake_ticket_backend.dart';

TicketRepositoryApi repoFor(FakeTicketBackend backend) => TicketRepositoryApi(
  remote: TicketRemoteDataSource(ApiClient(baseUrl: 'http://test/api', httpClient: backend.client)),
);

TicketViewModel vmFor(TicketRepositoryApi repo, {DateTime Function()? clock}) {
  final hitung = HitungTotal(repository: repo);
  return TicketViewModel(
    ambilTiket: AmbilTiket(repository: repo),
    ambilTiketSaya: AmbilTiketSaya(repository: repo),
    ambilRiwayatTransaksi: AmbilRiwayatTransaksi(repository: repo),
    ambilInfoPembelian: AmbilInfoPembelian(repository: repo),
    buatPesanan: BuatPesanan(repository: repo, hitungTotal: hitung),
    hitungTotal: hitung,
    mulaiPembayaran: MulaiPembayaran(repository: repo),
    cekStatusPesanan: CekStatusPesanan(repository: repo),
    batalkanPesanan: BatalkanPesanan(repository: repo),
    ambilPenggunaAktif: AmbilPenggunaAktif(repository: SessionStore()),
    clock: clock,
  );
}

void main() {
  test('info pembelian: jadwal & tanggal default dari server, metode pembayaran', () async {
    final repo = repoFor(FakeTicketBackend());
    final info = await AmbilInfoPembelian(repository: repo).execute();
    expect(info.schedule.isOpen, isTrue);
    expect(info.schedule.today, DateTime(2026, 12, 1));
    expect(info.schedule.defaultVisitDate, DateTime(2026, 12, 1));
    expect(info.paymentMethods.map((m) => m.code), ['qris', 'bca_va', 'gopay']);
    expect(await repo.getPricePerTicket('Turis'), 15000);

    // Jadwal kunjungan dari server: weekday 07.00–19.30, weekend 07.00–22.00.
    final selasa = info.schedule.visitSchedule.forDate(DateTime(2026, 12, 1));
    expect((selasa.day, selasa.open, selasa.close, selasa.weekend), ('Selasa', '07:00', '19:30', false));
    final sabtu = info.schedule.visitSchedule.forDate(DateTime(2026, 12, 5));
    expect((sabtu.day, sabtu.close, sabtu.weekend), ('Sabtu', '22:00', true));
    final minggu = info.schedule.visitSchedule.forDate(DateTime(2026, 12, 6));
    expect((minggu.day, minggu.close, minggu.weekend), ('Minggu', '22:00', true));
    expect(selasa.contains(7, 0), isTrue);
    expect(selasa.contains(19, 30), isTrue);
    expect(selasa.contains(19, 31), isFalse);
    expect(selasa.contains(6, 59), isFalse);
    expect(sabtu.contains(21, 59), isTrue);
    expect(sabtu.contains(22, 1), isFalse);

    // Setelah jam kunjungan hari ini berakhir: pembelian TETAP dibuka (24 jam), default besok.
    final malam = await AmbilInfoPembelian(repository: repoFor(FakeTicketBackend(kunjunganHariIniBerakhir: true))).execute();
    expect(malam.schedule.isOpen, isTrue);
    expect(malam.schedule.todayVisitEnded, isTrue);
    expect(malam.schedule.defaultVisitDate, DateTime(2026, 12, 2));
    expect(malam.schedule.message, contains('24 jam'));
  });

  test('buat pesanan: validasi input & body ke server (tanpa user_id/total dari klien)', () async {
    final backend = FakeTicketBackend();
    final repo = repoFor(backend);
    final buat = BuatPesanan(repository: repo, hitungTotal: HitungTotal(repository: repo));
    await expectLater(
      buat.execute(visitorName: 'Ni', visitDate: DateTime(2026, 12, 1), visitTime: '09:30', category: 'Turis'),
      throwsArgumentError,
    );
    await expectLater(
      buat.execute(visitorName: 'Nina', visitDate: null, visitTime: '09:30', category: 'Turis'),
      throwsArgumentError,
    );
    await expectLater(
      buat.execute(visitorName: 'Nina', visitDate: DateTime(2026, 12, 1), visitTime: '09:30', category: 'VIP'),
      throwsArgumentError,
    );
    final order = await buat.execute(
      visitorName: 'Nina',
      visitDate: DateTime(2026, 12, 1, 18),
      visitTime: '09:30',
      category: 'Turis',
    );
    final body = jsonDecode(backend.requests.last.body) as Map<String, dynamic>;
    expect(body, {
      'nama_pengunjung': 'Nina',
      'tanggal_kunjungan': '2026-12-01',
      'waktu_kunjungan': '09:30',
      'kategori_pengunjung': 'Turis',
    }, reason: '1 akun = 1 tiket per tanggal: jumlah tidak dikirim, ditentukan server');
    expect(order.status, OrderStatus.awaitingPayment);
    expect(order.ticketCount, 1);
    expect(order.totalPrice, 15000);
    expect(order.subtotal, 15000);
    expect(order.serviceFee, 0);
    expect(order.paymentDeadline!.isAtSameMomentAs(DateTime.utc(2026, 12, 1, 3, 10)), isTrue);
    expect(order.ticketCode, isNull);
  });

  test('pembayaran: wajib pilih metode; status hanya dari server; tiket setelah payment gateway terverifikasi', () async {
    final backend = FakeTicketBackend();
    final repo = repoFor(backend);
    final order = await repo.createOrder(
      OrderRequest(visitorName: 'Nina', visitDate: DateTime(2026, 12, 1), visitTime: '09:30', category: 'Turis'),
    );
    final mulai = MulaiPembayaran(repository: repo);
    await expectLater(mulai.execute(order: order, methodCode: null), throwsArgumentError);
    final dibayar = await mulai.execute(order: order, methodCode: 'qris');
    expect(dibayar.payment?.state, PaymentState.pending);
    // QRIS: instruksi (QR) ditampilkan di aplikasi, bukan halaman web.
    expect(dibayar.payment?.paymentUrl, isNull);
    expect(dibayar.payment?.instruction?.type, PaymentInstructionType.qris);
    expect(dibayar.payment?.instruction?.qrString, startsWith('000201'));
    expect(dibayar.payment?.instruction?.qrImageUrl, startsWith('https://api.sandbox.midtrans.com/v2/qris/'));
    expect(dibayar.payment?.instruction?.isSandbox, isTrue);
    expect(dibayar.payment?.amount, order.totalPrice);
    // VA: bank + nomor VA.
    final va = await mulai.execute(order: order, methodCode: 'bca_va');
    expect(va.payment?.instruction?.type, PaymentInstructionType.virtualAccount);
    expect(va.payment?.instruction?.bank, 'BCA');
    expect(va.payment?.instruction?.number, '12345678901');
    // E-wallet: halaman Snap.
    final gopay = await mulai.execute(order: order, methodCode: 'gopay');
    expect(gopay.payment?.paymentUrl, startsWith('https://app.sandbox.midtrans.com/'));
    expect(gopay.payment?.instruction, isNull);

    final cek = CekStatusPesanan(repository: repo);
    final pending = await cek.execute(order.code);
    expect(pending.order.status, OrderStatus.awaitingPayment);
    expect(pending.ticket, isNull);

    backend.konfirmasiGateway(order.code);
    final lunas = await cek.execute(order.code);
    expect(lunas.order.isPaid, isTrue);
    expect(lunas.ticket?.usage, TicketUsage.active);
    expect(lunas.ticket?.canShowQr, isTrue);
    expect(lunas.ticket?.orderCode, order.code);
    await expectLater(mulai.execute(order: lunas.order, methodCode: 'qris'), throwsStateError);
  });

  test('pembayaran gagal -> boleh pilih metode lain; kedaluwarsa -> final', () async {
    final backend = FakeTicketBackend();
    final repo = repoFor(backend);
    final order = await repo.createOrder(
      OrderRequest(visitorName: 'Nina', visitDate: DateTime(2026, 12, 1), visitTime: '09:30', category: 'Lokal'),
    );
    await repo.startPayment(order.code, 'qris');
    backend.konfirmasiGateway(order.code, status: 'FAILED');
    final gagal = (await repo.checkOrderStatus(order.code)).order;
    expect(gagal.status, OrderStatus.failed);
    expect(gagal.canPay, isTrue);
    expect((await MulaiPembayaran(repository: repo).execute(order: gagal, methodCode: 'bca_va')).payment?.method, 'bca_va');
    backend.konfirmasiGateway(order.code, status: 'EXPIRED');
    final habis = (await repo.checkOrderStatus(order.code)).order;
    expect(habis.isFinalFailure, isTrue);
    await expectLater(MulaiPembayaran(repository: repo).execute(order: habis, methodCode: 'qris'), throwsStateError);
  });

  test('jam perangkat tidak dipakai: hitung mundur memakai jam server', () async {
    // Jam perangkat dimajukan 5 jam dari jam server.
    final deviceNow = DateTime.utc(2026, 12, 1, 8);
    final vm = vmFor(repoFor(FakeTicketBackend()), clock: () => deviceNow);
    final info = await vm.muatInfoPembelian();
    expect(info!.schedule.isOpen, isTrue); // keputusan buka/tutup dari server
    expect(vm.waktuServer.isAtSameMomentAs(DateTime.utc(2026, 12, 1, 3)), isTrue); // 10.00 WIB
  });

  test('ViewModel: pesanan -> bayar -> cek status -> tiket muncul; pengelompokan tiket', () async {
    final backend = FakeTicketBackend();
    backend.tiket['KH-AKTIF'] = FakeTicketBackend.tiketJson('KH-AKTIF', kodePesanan: 'KHO-A');
    backend.tiket['KH-REENTRY'] = FakeTicketBackend.tiketJson('KH-REENTRY', status: 'CHECKED_IN', checkIn: '2026-12-01T02:00:00.000Z');
    backend.tiket['KH-DIPAKAI'] = FakeTicketBackend.tiketJson('KH-DIPAKAI', tanggal: '2026-11-20', status: 'CHECKED_IN', qr: false);
    backend.tiket['KH-EXPIRED'] = FakeTicketBackend.tiketJson('KH-EXPIRED', tanggal: '2026-11-21', status: 'EXPIRED', qr: false);
    final vm = vmFor(repoFor(backend));
    await vm.muatInfoPembelian();

    final order = await vm.buatPesanan(visitorName: 'Nina', visitDate: DateTime(2026, 12, 1), visitTime: '09:30', category: 'Turis');
    expect(order, isNotNull);
    final bayar = await vm.mulaiPembayaran(order!, 'qris');
    expect(bayar?.payment?.instruction, isNotNull);
    expect((await vm.cekStatus(order.code))?.ticket, isNull);
    backend.konfirmasiGateway(order.code);
    final lunas = await vm.cekStatus(order.code);
    expect(lunas?.ticket, isNotNull);
    expect(vm.tiketSaya.any((t) => t.ticketCode == lunas!.ticket!.ticketCode), isTrue);

    await vm.ambilDataTiketSaya();
    expect(vm.tiketAktif.map((t) => t.ticketCode), containsAll(['KH-AKTIF', 'KH-REENTRY']));
    expect(vm.tiketDigunakan.map((t) => t.ticketCode), ['KH-DIPAKAI']);
    expect(vm.tiketKedaluwarsa.map((t) => t.ticketCode), ['KH-EXPIRED']);
    expect(vm.tiketKedaluwarsa.single.canShowQr, isFalse);
    expect(vm.riwayatTransaksi.map((o) => o.code), contains(order.code));
  });

  test('pembelian 24 jam: malam hari tetap bisa untuk tanggal lain; tiket hari ini ditolak bila jam kunjungan berakhir', () async {
    final vm = vmFor(repoFor(FakeTicketBackend(kunjunganHariIniBerakhir: true)));
    final besok = await vm.buatPesanan(visitorName: 'Nina', visitDate: DateTime(2026, 12, 2), visitTime: '09:30', category: 'Turis');
    expect(besok, isNotNull);
    expect(besok!.visitHours?.day, 'Rabu');
    expect(besok.visitHours?.close, '19:30');
    final hariIni = await vm.buatPesanan(visitorName: 'Nina', visitDate: DateTime(2026, 12, 1), visitTime: '10:00', category: 'Lokal');
    expect(hariIni, isNull);
    expect(vm.errorMessage, contains('Jam kunjungan hari ini sudah berakhir'));
  });

  test('jam kunjungan divalidasi server sesuai hari: weekday 19.31 ditolak, Sabtu 21.00 boleh', () async {
    final vm = vmFor(repoFor(FakeTicketBackend()));
    expect(await vm.buatPesanan(visitorName: 'Nina', visitDate: DateTime(2026, 12, 3), visitTime: '19:31', category: 'Turis'), isNull);
    expect(vm.errorMessage, contains('07.00–19.30 WIB'));
    final sabtu = await vm.buatPesanan(visitorName: 'Nina', visitDate: DateTime(2026, 12, 5), visitTime: '21:00', category: 'Turis');
    expect(sabtu?.visitHours?.day, 'Sabtu');
    expect(sabtu?.visitHours?.close, '22:00');
  });

  test('batalkan pesanan (kembali ubah pesanan)', () async {
    final repo = repoFor(FakeTicketBackend());
    final order = await repo.createOrder(
      OrderRequest(visitorName: 'Nina', visitDate: DateTime(2026, 12, 1), visitTime: '09:30', category: 'Turis'),
    );
    final batal = await BatalkanPesanan(repository: repo).execute(order);
    expect(batal.status, OrderStatus.cancelled);
    await expectLater(BatalkanPesanan(repository: repo).execute(batal), throwsStateError);
  });

  test('pemetaan status & QR: QR tidak dipakai bila server menyatakan tidak tersedia', () async {
    final backend = FakeTicketBackend();
    final json = FakeTicketBackend.tiketJson('KH-X', status: 'EXPIRED', qr: false)..['qr'] = 'KHT1.bocor';
    backend.tiket['KH-X'] = json;
    final ticket = await repoFor(backend).getTicketByCode('KH-X');
    expect(ticket?.usage, TicketUsage.expired);
    expect(ticket?.qrData, isNull);
    expect(await repoFor(backend).getTicketByCode('KH-TIDAK-ADA'), isNull);
  });

  test('1 akun = 1 tiket per tanggal: pesanan kedua di tanggal sama ditolak server (pesan jelas), tanggal lain boleh', () async {
    final backend = FakeTicketBackend();
    final vm = vmFor(repoFor(backend));
    final pertama = await vm.buatPesanan(visitorName: 'Nina', visitDate: DateTime(2026, 12, 1), visitTime: '09:30', category: 'Turis');
    expect(pertama, isNotNull);
    final kedua = await vm.buatPesanan(visitorName: 'Nina', visitDate: DateTime(2026, 12, 1), visitTime: '11:00', category: 'Lokal');
    expect(kedua, isNull);
    expect(vm.errorMessage, contains(pertama!.code));
    await vm.mulaiPembayaran(pertama, 'qris');
    backend.konfirmasiGateway(pertama.code);
    expect(await vm.buatPesanan(visitorName: 'Nina', visitDate: DateTime(2026, 12, 1), visitTime: '09:30', category: 'Turis'), isNull);
    expect(vm.errorMessage, contains('satu tiket per tanggal'));
    expect(await vm.buatPesanan(visitorName: 'Nina', visitDate: DateTime(2026, 12, 2), visitTime: '09:30', category: 'Turis'), isNotNull);
    expect(backend.pesanan, hasLength(2));
  });

  test('instruksi pembayaran yang rusak / non-https diabaikan', () {
    final order = TicketModel.order({
      'kode_pesanan': 'KHO-X',
      'tanggal_kunjungan': '2026-12-01',
      'status': 'MENUNGGU_PEMBAYARAN',
      'total': 5000,
      'pembayaran': {
        'invoice_number': 'KHO-X-P1',
        'metode': 'other_qris',
        'status': 'PENDING',
        'jumlah': 5000,
        'instruksi': {'jenis': 'QRIS', 'qr_string': '0002X', 'qr_image_url': 'http://bukan-https', 'simulator_url': 'javascript:alert(1)'},
      },
    });
    expect(order.payment?.instruction?.qrImageUrl, isNull);
    expect(order.payment?.instruction?.simulatorUrl, isNull);
    expect(order.payment?.instruction?.isSandbox, isFalse);
    final kosong = TicketModel.order({
      'kode_pesanan': 'KHO-Y',
      'tanggal_kunjungan': '2026-12-01',
      'status': 'MENUNGGU_PEMBAYARAN',
      'pembayaran': {'invoice_number': 'KHO-Y-P1', 'metode': 'bca_va', 'status': 'PENDING', 'instruksi': {'jenis': 'VA', 'bank': 'BCA'}},
    });
    expect(kosong.payment?.instruction, isNull, reason: 'VA tanpa nomor tidak ditampilkan');
  });

  test('akses Maps: hanya tiket dibayar & berlaku hari ini (ACTIVE / CHECKED_IN), dari server', () async {
    final backend = FakeTicketBackend();
    final repo = repoFor(backend);
    final vm = MapAccessViewModel(cekAksesPeta: CekAksesPeta(repository: repo));
    expect(vm.granted, isFalse);
    await vm.refresh();
    expect(vm.granted, isFalse);
    // Tiket untuk tanggal lain belum memberi akses.
    backend.tiket['KH-BESOK'] = FakeTicketBackend.tiketJson('KH-BESOK', tanggal: '2026-12-03');
    await vm.refresh();
    expect(vm.granted, isFalse);
    expect(vm.access?.nextTicketDate, DateTime(2026, 12, 3));
    // Tiket kedaluwarsa / dibatalkan tidak memberi akses.
    backend.tiket['KH-EXP'] = FakeTicketBackend.tiketJson('KH-EXP', status: 'EXPIRED', qr: false);
    backend.tiket['KH-BATAL'] = FakeTicketBackend.tiketJson('KH-BATAL', status: 'CANCELLED', qr: false);
    await vm.refresh();
    expect(vm.granted, isFalse);
    // Sudah check-in hari ini (re-entry) tetap boleh.
    backend.tiket['KH-IN'] = FakeTicketBackend.tiketJson('KH-IN', status: 'CHECKED_IN', checkIn: '2026-12-01T02:00:00.000Z');
    await vm.refresh();
    expect(vm.granted, isTrue);
    expect(vm.access?.ticketCode, 'KH-IN');
    expect(backend.requests.where((r) => r.url.path == '/api/tiket/cek-akses'), hasLength(4));
  });

  test('mode tanpa backend: Maps terkunci (hak akses tidak bisa diverifikasi)', () async {
    final vm = MapAccessViewModel(cekAksesPeta: const CekAksesPeta(repository: TicketRepositoryUnavailable()));
    await vm.refresh();
    expect(vm.granted, isFalse);
  });
}
