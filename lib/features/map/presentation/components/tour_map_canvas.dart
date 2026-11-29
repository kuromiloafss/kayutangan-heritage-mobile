import 'package:flutter/material.dart';

import '../../domain/entities/geo_point.dart';
import 'osm_tour_map.dart';

/// Kontrol kamera peta.
abstract class TourMapController {
  void moveTo(GeoPoint point, {double zoom = 17.8});

  /// Menampilkan seluruh titik di layar (mis. satu rute utuh).
  void fitPoints(List<GeoPoint> points);

  double get zoom;

  /// Zoom in (+) / out (-) dari tombol.
  void zoomBy(double delta);
}

/// Data marker tempat wisata.
class TourMapMarker {
  final String id;
  final GeoPoint point;
  final IconData icon;

  /// Emoji kategori (ditampilkan di marker; [icon] hanya cadangan).
  final String? emoji;
  final Color color;
  final bool selected;
  final String title;
  final VoidCallback onTap;

  const TourMapMarker({
    required this.id,
    required this.point,
    required this.icon,
    this.emoji,
    required this.color,
    required this.selected,
    required this.title,
    required this.onTap,
  });
}

/// Marker sementara (lokasi umum hasil pencarian).
class TourMapPin {
  final GeoPoint point;
  final String title;

  const TourMapPin({required this.point, required this.title});
}

/// Komponen peta wisata berbasis OpenStreetMap (flutter_map, tanpa API key
/// berbayar).
class TourMapCanvas extends StatelessWidget {
  final GeoPoint center;
  final GeoPoint? userPosition;
  final String userLabel;
  final List<TourMapMarker> markers;

  /// Garis panduan dari posisi pengguna ke tempat terpilih.
  final List<GeoPoint> routePoints;

  /// Jalur tambahan (opsional).
  final List<GeoPoint> pathPoints;
  final TourMapPin? searchPin;
  final ValueChanged<TourMapController> onMapReady;

  const TourMapCanvas({
    super.key,
    required this.center,
    required this.userPosition,
    required this.userLabel,
    required this.markers,
    required this.routePoints,
    required this.onMapReady,
    this.pathPoints = const [],
    this.searchPin,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: OsmTourMap(
        center: center,
        userPosition: userPosition,
        userLabel: userLabel,
        markers: markers,
        routePoints: routePoints,
        pathPoints: pathPoints,
        searchPin: searchPin,
        onMapReady: onMapReady,
      ),
    );
  }
}
