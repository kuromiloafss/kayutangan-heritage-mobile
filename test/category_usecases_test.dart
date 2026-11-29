import 'package:flutter_test/flutter_test.dart';
import 'package:kayutangan_heritage/features/category/data/repositories/category_repository_memory.dart';
import 'package:kayutangan_heritage/features/category/domain/usecases/ambil_kategori.dart';
import 'package:kayutangan_heritage/features/category/domain/usecases/ambil_place_by_kategori.dart';
import 'package:kayutangan_heritage/features/category/domain/usecases/ambil_ulasan.dart';
import 'package:kayutangan_heritage/features/category/domain/usecases/tambah_ulasan.dart';

void main() {
  test(
    'category queries distinguish home categories from all categories',
    () async {
      final repository = CategoryRepositoryMemory();
      final useCase = AmbilKategori(repository: repository);

      expect(await useCase.execute(homeOnly: true), hasLength(8));
      final all = await useCase.execute();
      expect(all, hasLength(9));
      expect(all.map((category) => category.title), contains('Ulasan'));
    },
  );

  test('places are filtered by the selected category', () async {
    final repository = CategoryRepositoryMemory();
    final useCase = AmbilPlaceByKategori(repository: repository);

    final cafes = await useCase.execute(categoryId: 'cafe');
    expect(cafes, isNotEmpty);
    expect(cafes.every((place) => place.categoryKey == 'cafe'), isTrue);

    final reviews = await useCase.execute(categoryId: 'reviews');
    expect(reviews.length, greaterThan(cafes.length));

    await expectLater(useCase.execute(categoryId: ' '), throwsArgumentError);
  });

  test(
    'place reviews update their summary and reject invalid submissions',
    () async {
      final now = DateTime(2026, 11, 27, 9);
      final repository = CategoryRepositoryMemory(clock: () => now);
      final place = (await AmbilPlaceByKategori(
        repository: repository,
      ).execute(categoryId: 'photo_spot')).first;
      final getReviews = AmbilUlasan(repository: repository);
      final addReview = TambahUlasan(repository: repository, clock: () => now);

      await expectLater(
        addReview.execute(
          placeId: place.id,
          userName: ' ',
          rating: 5,
          comment: 'Bagus sekali',
        ),
        throwsArgumentError,
      );
      await expectLater(
        addReview.execute(
          placeId: place.id,
          userName: 'Budi',
          rating: 6,
          comment: 'Bagus sekali',
        ),
        throwsArgumentError,
      );
      await expectLater(
        addReview.execute(
          placeId: place.id,
          userName: 'Budi',
          rating: 4,
          comment: 'ok',
        ),
        throwsArgumentError,
      );

      await addReview.execute(
        placeId: place.id,
        userName: 'Budi',
        rating: 3,
        comment: 'Cukup nyaman',
      );

      final summary = await getReviews.execute(
        placeId: place.id,
        initialRating: place.initialRating,
      );
      expect(summary.reviews, hasLength(3));
      expect(summary.reviews.first.userName, 'Budi');
      expect(summary.reviews.first.createdAt, now);
      expect(summary.averageRating, 4.2);
    },
  );
}
