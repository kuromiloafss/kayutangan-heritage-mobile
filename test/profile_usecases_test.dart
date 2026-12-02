import 'package:flutter_test/flutter_test.dart';
import 'package:kayutangan_heritage/features/account/data/repositories/profile_repository_memory.dart';
import 'package:kayutangan_heritage/features/account/domain/entities/profile.dart';
import 'package:kayutangan_heritage/features/account/domain/usecases/ambil_profil.dart';
import 'package:kayutangan_heritage/features/account/domain/usecases/ubah_profil.dart';
import 'package:kayutangan_heritage/features/auth/data/session/session_store.dart';
import 'package:kayutangan_heritage/features/auth/domain/entities/user.dart';

void main() {
  test('profile is initialised from the logged-in user', () async {
    final session = SessionStore()
      ..setUser(
        const User(
          id: '1',
          name: 'Nina',
          email: 'nina@example.com',
          phone: '081234567890',
        ),
      );
    final profile = await AmbilProfil(
      repository: ProfileRepositoryMemory(sessionStore: session),
    ).execute();

    expect(profile.name, 'Nina');
    expect(profile.email, 'nina@example.com');
    expect(profile.birthDate, isNull);
  });

  test(
    'profile updates are validated and returned by subsequent reads',
    () async {
      final session = SessionStore()
        ..setUser(const User(id: '1', name: 'Nina', email: 'nina@example.com'));
      final repository = ProfileRepositoryMemory(sessionStore: session);
      final update = UbahProfil(
        repository: repository,
        clock: () => DateTime(2026, 11, 27),
      );

      await expectLater(
        update.execute(
          profile: const Profile(name: 'Nina', email: 'bad', phone: ''),
        ),
        throwsArgumentError,
      );
      await expectLater(
        update.execute(
          profile: Profile(
            name: 'Nina',
            email: 'nina@example.com',
            phone: '',
            birthDate: DateTime(2030),
          ),
        ),
        throwsArgumentError,
      );

      // Nomor baru tanpa kode negara ditolak.
      await expectLater(
        update.execute(
          profile: const Profile(name: 'Nina', email: 'nina@example.com', phone: '081234567890'),
        ),
        throwsArgumentError,
      );

      await update.execute(
        profile: Profile(
          name: ' Nina Putri ',
          email: 'nina@example.com',
          phone: '+6281234567890',
          birthDate: DateTime(2000, 7, 12),
          domicile: 'Malang',
        ),
      );

      final profile = await AmbilProfil(repository: repository).execute();
      expect(profile.name, 'Nina Putri');
      expect(profile.domicile, 'Malang');
    },
  );

  test('profile requires a session', () async {
    final repository = ProfileRepositoryMemory(sessionStore: SessionStore());
    await expectLater(repository.getProfile(), throwsStateError);
  });
}
