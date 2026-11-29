import '../../../category/domain/entities/place.dart';
import '../entities/tour_route.dart';

abstract class TourRepository {
  Future<List<Place>> getTourPlaces();

  Future<TourRoute> getTourRoute();
}
