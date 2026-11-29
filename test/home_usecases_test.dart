import 'package:flutter_test/flutter_test.dart';
import 'package:kayutangan_heritage/features/category/data/repositories/category_repository_memory.dart';
import 'package:kayutangan_heritage/features/category/domain/usecases/ambil_kategori.dart';
import 'package:kayutangan_heritage/features/home/data/repositories/home_repository_memory.dart';
import 'package:kayutangan_heritage/features/home/domain/usecases/ambil_kategori_beranda.dart';
import 'package:kayutangan_heritage/features/home/presentation/viewmodels/home_view_model.dart';

void main() {
  test('home categories reuse the shared category repository data', () async {
    final categoryRepository = CategoryRepositoryMemory();
    final homeCategories = await AmbilKategoriBeranda(
      repository: HomeRepositoryMemory(categoryRepository: categoryRepository),
    ).execute();

    expect(homeCategories, hasLength(8));
    expect(homeCategories.first.id, 'photo_spot');
    expect(homeCategories.any((category) => category.id == 'reviews'), isFalse);
  });

  test('home view model loads once and exposes loading state', () async {
    final categoryRepository = CategoryRepositoryMemory();
    final vm = HomeViewModel(
      ambilKategoriBeranda: AmbilKategoriBeranda(
        repository: HomeRepositoryMemory(
          categoryRepository: categoryRepository,
        ),
      ),
      ambilSemuaKategori: AmbilKategori(repository: categoryRepository),
    );
    addTearDown(vm.dispose);

    final future = vm.ambilDataKategori();
    expect(vm.isLoading, isTrue);
    await future;
    expect(vm.isLoading, isFalse);
    expect(vm.kategori, hasLength(8));
    expect(vm.semuaKategori, hasLength(9));
  });
}
