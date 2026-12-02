import 'package:flutter_test/flutter_test.dart';
import 'package:kayutangan_heritage/core/utils/phone_classifier.dart';
import 'package:kayutangan_heritage/core/storage/secure_storage.dart';
import 'package:kayutangan_heritage/core/storage/token_storage.dart';
import 'package:kayutangan_heritage/features/auth/data/datasources/session_local_datasource.dart';
import 'package:kayutangan_heritage/features/auth/data/repositories/auth_repository_mock.dart';
import 'package:kayutangan_heritage/features/auth/data/session/session_store.dart';
import 'package:kayutangan_heritage/features/auth/domain/entities/user.dart';
import 'package:kayutangan_heritage/features/auth/domain/usecases/login_user.dart';
import 'package:kayutangan_heritage/features/auth/domain/usecases/register_user.dart';

void main() {
  late InMemorySecureStorage storage;
  late SessionStore sessionStore;
  late AuthRepositoryMock repository;

  setUp(() {
    storage = InMemorySecureStorage();
    sessionStore = SessionStore();
    repository = AuthRepositoryMock(
      local: SessionLocalDataSource(
        storage: storage,
        tokenStorage: TokenStorage(storage),
      ),
      sessionStore: sessionStore,
      adminEmail: 'admin@kayutangan.test',
    );
  });

  test('registration validates input and rejects duplicate accounts', () async {
    final registerUser = RegisterUser(repository: repository);

    await expectLater(
      registerUser.execute(
        name: 'Budi',
        email: 'not-an-email',
        phone: '',
        password: 'rahasia123',
        confirmPassword: 'rahasia123',
      ),
      throwsArgumentError,
    );
    await expectLater(
      registerUser.execute(
        name: 'Budi',
        email: 'budi@example.com',
        phone: '',
        password: 'short',
        confirmPassword: 'short',
      ),
      throwsArgumentError,
    );

    await registerUser.execute(
      name: 'Budi',
      email: 'budi@example.com',
      phone: '',
      password: 'rahasia123',
      confirmPassword: 'rahasia123',
    );
    await expectLater(
      registerUser.execute(
        name: 'Budi Lain',
        email: 'BUDI@example.com',
        phone: '',
        password: 'rahasia123',
        confirmPassword: 'rahasia123',
      ),
      throwsStateError,
    );
  });

  test('login requires a registered user and matching password', () async {
    await RegisterUser(repository: repository).execute(
      name: 'Budi',
      email: 'budi@example.com',
      phone: '+6281234567890',
      password: 'rahasia123',
      confirmPassword: 'rahasia123',
    );
    final loginUser = LoginUser(repository: repository);

    await expectLater(
      loginUser.execute(identifier: '', password: 'rahasia123'),
      throwsArgumentError,
    );
    await expectLater(
      loginUser.execute(identifier: 'budi@example.com', password: 'wrong'),
      throwsStateError,
    );

    final session = await loginUser.execute(
      identifier: '+6281234567890',
      password: 'rahasia123',
    );
    expect(session.user.name, 'Budi');
    expect(session.user.role, UserRole.visitor);
    expect(session.user.jenisPengguna, JenisPengguna.lokal);
    expect(sessionStore.currentUser?.email, 'budi@example.com');
  });

  test('daftar: nomor wajib berkode negara; tanpa kode negara / tidak valid ditolak', () async {
    for (final nomor in ['081234567890', '+44712345678', '+62812', '+999123456789', '+62abc12345678']) {
      await expectLater(
        RegisterUser(repository: repository).execute(
          name: 'Budi',
          email: 'x${nomor.hashCode}@example.com',
          phone: nomor,
          password: 'rahasia123',
          confirmPassword: 'rahasia123',
        ),
        throwsArgumentError,
        reason: nomor,
      );
    }
  });

  test(
    'session is persisted securely and restored, then cleared on logout',
    () async {
      await RegisterUser(repository: repository).execute(
        name: 'Admin',
        email: 'admin@kayutangan.test',
        phone: '',
        password: 'rahasia123',
        confirmPassword: 'rahasia123',
      );
      await LoginUser(repository: repository)
          .execute(identifier: 'admin@kayutangan.test', password: 'rahasia123');

      // Password tidak boleh ikut tersimpan di sesi.
      final stored = await storage.read('auth.session_user');
      expect(stored, isNotNull);
      expect(stored, isNot(contains('rahasia123')));

      final restoredStore = SessionStore();
      final restored = await AuthRepositoryMock(
        local: SessionLocalDataSource(
          storage: storage,
          tokenStorage: TokenStorage(storage),
        ),
        sessionStore: restoredStore,
      ).restoreSession();
      expect(restored?.user.isAdmin, isTrue);
      expect(restoredStore.isAdmin, isTrue);

      await repository.logout();
      expect(sessionStore.isLoggedIn, isFalse);
      expect(await storage.read('auth.session_user'), isNull);
    },
  );
}
