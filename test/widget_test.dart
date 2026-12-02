import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kayutangan_heritage/app.dart';
import 'package:kayutangan_heritage/core/localization/app_language.dart';
import 'package:kayutangan_heritage/core/routing/app_routes.dart';
import 'package:kayutangan_heritage/core/services/notification_payload.dart';
import 'package:kayutangan_heritage/features/ticket/presentation/views/my_tickets_page.dart';
import 'package:kayutangan_heritage/features/auth/presentation/views/login_page.dart';
import 'package:kayutangan_heritage/features/home/presentation/views/home_page.dart';

import 'helpers/fakes.dart';

void main() {
  setUp(() => AppLanguage.currentLocale.value = 'id');

  testWidgets('welcome screen is displayed and language can be switched', (
    tester,
  ) async {
    final deps = createTestDependencies();
    await tester.pumpWidget(KayutanganApp(dependencies: deps));
    await tester.pumpAndSettle();

    expect(find.text('Kampoeng Heritage\nKayutangan'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);

    await tester.tap(find.text('🇬🇧 EN'));
    await tester.pumpAndSettle();
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);
  });

  testWidgets('login form validates input before submitting', (tester) async {
    final deps = createTestDependencies();
    await tester.pumpWidget(KayutanganApp(dependencies: deps));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Email atau nomor telepon wajib diisi'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi'), findsOneWidget);
  });

  testWidgets('notification opened before login is handled after home loads', (
    tester,
  ) async {
    final deps = createTestDependencies();
    // Simulasi aplikasi dibuka dari notifikasi saat kondisi terminated.
    deps.openNotification(
      const NotificationPayload(type: NotificationType.ticket),
    );
    await tester.pumpWidget(KayutanganApp(dependencies: deps));
    await tester.pumpAndSettle();
    expect(find.byType(MyTicketsPage), findsNothing);

    await deps.authViewModel.register(
      name: 'Nina',
      email: 'nina@example.com',
      phone: '',
      password: 'rahasia123',
      confirmPassword: 'rahasia123',
      languageCode: 'id',
    );
    deps.navigatorKey.currentState!.pushNamedAndRemoveUntil(
      AppRoutes.home,
      (_) => false,
    );
    await tester.pumpAndSettle();

    expect(find.byType(MyTicketsPage), findsOneWidget);
    expect(find.text('Tidak ada tiket aktif'), findsOneWidget);
  });

  testWidgets('register flow lands on home and tabs can be switched', (
    tester,
  ) async {
    final deps = createTestDependencies();
    await tester.pumpWidget(KayutanganApp(dependencies: deps));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Nina Putri');
    await tester.enterText(fields.at(1), 'nina@example.com');
    // Default Indonesia: "+62" + bendera di kiri kolom nomor.
    String kode() => tester.widget<Text>(find.byKey(const Key('kode-negara-terpilih'))).data!;
    expect(kode(), '+62');
    expect(find.byKey(const Key('bendera-ID')), findsOneWidget);

    Future<void> pilih(String cari, String iso) async {
      await tester.tap(find.byKey(const Key('pilih-kode-negara')));
      await tester.pumpAndSettle();
      expect(find.text('Pilih Kode Negara'), findsOneWidget);
      await tester.enterText(find.descendant(of: find.byKey(const Key('cari-negara')), matching: find.byType(TextFormField)), cari);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('negara-$iso')));
      await tester.pumpAndSettle();
    }

    await pilih('malay', 'MY');
    expect((kode(), find.byKey(const Key('bendera-MY')).evaluate().length), ('+60', 1));
    await pilih('Singapura', 'SG');
    expect((kode(), find.byKey(const Key('bendera-SG')).evaluate().length), ('+65', 1));
    await pilih('+44', 'GB');
    expect((kode(), find.byKey(const Key('bendera-GB')).evaluate().length), ('+44', 1));
    await pilih('amerika', 'US');
    expect((kode(), find.byKey(const Key('bendera-US')).evaluate().length), ('+1', 1));
    await pilih('indo', 'ID');
    expect(kode(), '+62');

    // Pengguna tidak mengetik kode negara; "0" di depan dibuang saat normalisasi.
    await tester.enterText(fields.at(2), '0812-3456-7890');
    await tester.pump();
    // Tidak ada label/penjelasan Lokal/Turis di form.
    for (final teks in ['Lokal', 'Turis', 'Orang Lokal']) {
      expect(find.textContaining(teks), findsNothing, reason: teks);
    }
    await tester.enterText(fields.at(3), 'rahasia123');
    await tester.enterText(fields.at(4), 'rahasia123');
    final submit = find.widgetWithText(ElevatedButton, 'Daftar');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text('Kategori Jelajah'), findsOneWidget);
    // Dikirim dalam format internasional E.164.
    expect(deps.sessionStore.currentUser?.phone, '+6281234567890');

    // Tab Akun menampilkan pengguna yang login (bukan data dummy).
    await tester.tap(find.text('Akun Anda'));
    await tester.pumpAndSettle();
    expect(find.text('Nina Putri'), findsOneWidget);

    // Tab Tiket: nama pengunjung terisi dari akun.
    await tester.tap(find.text('Tiket'));
    await tester.pumpAndSettle();
    expect(find.text('Beli Tiket'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Nina Putri'), findsOneWidget);
  });
}
