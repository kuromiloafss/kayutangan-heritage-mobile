import 'package:flutter_test/flutter_test.dart';
import 'package:kayutangan_heritage/core/localization/app_language.dart';
import 'package:kayutangan_heritage/core/services/camera_service.dart';
import 'package:kayutangan_heritage/core/services/location_service.dart';

import 'helpers/fakes.dart';

void main() {
  setUp(() => AppLanguage.currentLocale.value = 'id');

  test('auth view model logs in, and logout clears user state', () async {
    final deps = createTestDependencies();
    addTearDown(deps.dispose);
    final auth = deps.authViewModel;

    expect(
      await auth.login(
        identifier: 'nobody@example.com',
        password: 'rahasia123',
        languageCode: 'id',
      ),
      isFalse,
    );
    expect(auth.errorMessage, 'Akun tidak ditemukan');

    expect(
      await auth.register(
        name: 'Nina',
        email: 'nina@example.com',
        phone: '081234567890',
        password: 'rahasia123',
        confirmPassword: 'rahasia123',
        languageCode: 'id',
      ),
      isTrue,
    );
    expect(auth.isLoggedIn, isTrue);
    expect(auth.isSubmitting, isFalse);

    await deps.profileViewModel.ambilDataProfil();
    expect(deps.profileViewModel.profil?.name, 'Nina');

    await deps.logout();
    expect(auth.isLoggedIn, isFalse);
    expect(deps.sessionStore.isLoggedIn, isFalse);
    expect(deps.profileViewModel.profil, isNull);
    expect(deps.ticketViewModel.tiketSaya, isEmpty);
  });

  test('tanpa backend: pembelian tiket tidak disimulasikan (pesan jelas, tanpa tiket palsu)', () async {
    final deps = createTestDependencies();
    addTearDown(deps.dispose);
    await deps.authViewModel.register(
      name: 'Nina',
      email: 'nina@example.com',
      phone: '',
      password: 'rahasia123',
      confirmPassword: 'rahasia123',
      languageCode: 'id',
    );
    final vm = deps.ticketViewModel;
    expect(vm.formDefaults.visitorName, 'Nina');
    expect(await vm.muatInfoPembelian(), isNull);
    expect(vm.infoError, contains('memerlukan koneksi'));
    final order = await vm.buatPesanan(
      visitorName: 'Nina',
      visitDate: DateTime(2026, 12, 1),
      visitTime: '10:00',
      category: 'Lokal',
    );
    expect(order, isNull);
    await vm.ambilDataTiketSaya();
    expect(vm.tiketSaya, isEmpty);
  });

  test('camera is only usable by admins and supports retake/submit', () async {
    final camera = FakeCameraService();
    final location = FakeLocationService();
    final deps = createTestDependencies(
      cameraService: camera,
      locationService: location,
    );
    addTearDown(deps.dispose);

    // Pengunjung biasa tidak bisa memakai kamera.
    await deps.authViewModel.register(
      name: 'Nina',
      email: 'nina@example.com',
      phone: '',
      password: 'rahasia123',
      confirmPassword: 'rahasia123',
      languageCode: 'id',
    );
    final visitorVm = deps.createPlacePhotoViewModel();
    addTearDown(visitorVm.dispose);
    await visitorVm.capturePhoto();
    expect(camera.captureCalls, 0);
    await deps.logout();

    // Admin (MOCK_ADMIN_EMAIL) dapat mengambil, mengulang, dan mengirim foto.
    await deps.authViewModel.register(
      name: 'Admin',
      email: testConfig.mockAdminEmail,
      phone: '',
      password: 'rahasia123',
      confirmPassword: 'rahasia123',
      languageCode: 'id',
    );
    final vm = deps.createPlacePhotoViewModel();
    addTearDown(vm.dispose);
    await vm.load();
    expect(vm.isAdmin, isTrue);
    expect(vm.selectedPlace, isNotNull);

    await vm.capturePhoto();
    expect(vm.photo, isNotNull);

    vm.retake();
    await Future<void>.delayed(Duration.zero);
    expect(camera.captureCalls, 2);

    await vm.attachLocation();
    expect(vm.coordinates, isNotNull);

    expect(await vm.submit(note: 'Fasad depan'), isTrue);
    expect(vm.submissions, hasLength(1));
    expect(vm.submissions.first.hasLocation, isTrue);
    expect(vm.photo, isNull);
  });

  test('camera failures and denied location are surfaced to the UI', () async {
    final camera = FakeCameraService(
      result: const CameraResult.failure(
        CameraFailure.permissionPermanentlyDenied,
      ),
    );
    final deps = createTestDependencies(
      cameraService: camera,
      locationService: FakeLocationService(access: LocationAccess.denied),
    );
    addTearDown(deps.dispose);
    await deps.authViewModel.register(
      name: 'Admin',
      email: testConfig.mockAdminEmail,
      phone: '',
      password: 'rahasia123',
      confirmPassword: 'rahasia123',
      languageCode: 'id',
    );
    final vm = deps.createPlacePhotoViewModel();
    addTearDown(vm.dispose);

    await vm.capturePhoto();
    expect(vm.cameraFailure, CameraFailure.permissionPermanentlyDenied);
    expect(vm.photo, isNull);

    await vm.attachLocation();
    expect(vm.locationIssue, LocationAccess.denied);
    expect(vm.coordinates, isNull);
  });
}
