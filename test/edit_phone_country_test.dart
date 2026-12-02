// Edit profil: nomor tersimpan dipecah ke pemilih kode negara + nomor lokal;
// nomor baru dikirim dalam format E.164; nomor lama yang tidak diubah tidak
// dikirim ulang (akun lama 08… tetap aman).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kayutangan_heritage/core/components/app_button.dart';
import 'package:kayutangan_heritage/core/di/app_scope.dart';
import 'package:kayutangan_heritage/core/localization/app_language.dart';
import 'package:kayutangan_heritage/features/account/presentation/views/edit_account_info_page.dart';
import 'package:kayutangan_heritage/features/auth/domain/entities/user.dart';

import 'helpers/fakes.dart';

void main() {
  setUp(() => AppLanguage.currentLocale.value = 'id');

  Future<dynamic> buka(WidgetTester tester, String nomor) async {
    final deps = createTestDependencies();
    deps.sessionStore.setUser(User(id: '1', name: 'Nina Putri', email: 'nina@example.com', phone: nomor));
    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const EditAccountPage())),
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    return deps;
  }

  String kode(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('kode-negara-terpilih'))).data!;
  Finder kolom() => find.descendant(of: find.byKey(const Key('edit-phone')), matching: find.byType(TextFormField));

  Future<void> simpan(WidgetTester tester) async {
    final tombol = find.byType(AppButton).last;
    await tester.ensureVisible(tombol);
    await tester.tap(tombol);
    await tester.pumpAndSettle();
  }

  testWidgets('akun lama 08…: tampil +62 & nomor lokal; tidak diubah -> nomor tidak dikirim', (tester) async {
    final deps = await buka(tester, '081234567890');
    expect(kode(tester), '+62');
    expect(find.byKey(const Key('bendera-ID')), findsOneWidget);
    expect(tester.widget<TextFormField>(kolom()).controller!.text, '81234567890');
    await tester.enterText(find.widgetWithText(TextFormField, 'Nina Putri'), 'Nina P');
    await simpan(tester);
    expect(find.byType(EditAccountPage), findsNothing, reason: 'tersimpan');
    expect(deps.profileViewModel.profil?.phone, '', reason: 'kosong = tidak dikirim, server mempertahankan nomor');
  });

  testWidgets('ganti ke Malaysia: dikirim +60… (E.164), tanpa label Lokal/Turis', (tester) async {
    final deps = await buka(tester, '+6281234567890');
    expect(tester.widget<TextFormField>(kolom()).controller!.text, '81234567890');
    await tester.tap(find.byKey(const Key('pilih-kode-negara')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('negara-MY')));
    await tester.pumpAndSettle();
    expect(kode(tester), '+60');
    await tester.enterText(kolom(), '012-345 6789');
    await tester.pump();
    expect(find.textContaining('Turis'), findsNothing);
    expect(find.textContaining('Lokal'), findsNothing);
    await simpan(tester);
    expect(deps.profileViewModel.profil?.phone, '+60123456789');
  });

  testWidgets('nomor tidak valid untuk negara terpilih ditolak', (tester) async {
    await buka(tester, '+6281234567890');
    await tester.enterText(kolom(), '0812');
    await simpan(tester);
    expect(find.byType(EditAccountPage), findsOneWidget);
    expect(find.text('Nomor telepon tidak valid untuk +62'), findsOneWidget);
  });
}
