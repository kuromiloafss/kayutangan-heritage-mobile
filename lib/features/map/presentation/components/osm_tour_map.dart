import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/components/app_emoji.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/services/map_tiles.dart';
import '../../domain/entities/geo_point.dart';
import 'tour_map_canvas.dart';

/// Peta OpenStreetMap (flutter_map) — gratis, tanpa API key berbayar.
class OsmTourMap extends StatefulWidget {
  final GeoPoint center;
  final GeoPoint? userPosition;
  final String userLabel;
  final List<TourMapMarker> markers;
  final List<GeoPoint> routePoints;
  final List<GeoPoint> pathPoints;

  /// Marker sementara lokasi umum dari hasil pencarian.
  final TourMapPin? searchPin;
  final ValueChanged<TourMapController> onMapReady;

  const OsmTourMap({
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
  State<OsmTourMap> createState() => _OsmTourMapState();
}

class _OsmTourMapState extends State<OsmTourMap> implements TourMapController {
  final MapController _controller = MapController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onMapReady(this);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static const minZoom = 13.0;
  static const maxZoom = 19.0;

  @override
  void moveTo(GeoPoint point, {double zoom = 17.8}) {
    _controller.move(_toLatLng(point), zoom);
  }

  @override
  double get zoom => _controller.camera.zoom;

  @override
  void zoomBy(double delta) {
    final camera = _controller.camera;
    _controller.move(camera.center, (camera.zoom + delta).clamp(minZoom, maxZoom));
  }

  @override
  void fitPoints(List<GeoPoint> points) {
    if (points.isEmpty) return;
    if (points.length == 1) return moveTo(points.first);
    _controller.fitCamera(
      CameraFit.coordinates(
        coordinates: points.map(_toLatLng).toList(),
        padding: const EdgeInsets.fromLTRB(48, 170, 48, 230),
        maxZoom: 18,
      ),
    );
  }

  LatLng _toLatLng(GeoPoint point) => LatLng(point.latitude, point.longitude);

  @override
  Widget build(BuildContext context) {
    final userPosition = widget.userPosition;
    return FlutterMap(
      mapController: _controller,
      options: MapOptions(
        initialCenter: _toLatLng(widget.center),
        initialZoom: 17.5,
        minZoom: minZoom,
        maxZoom: maxZoom,
        // Geser, cubit dua jari, ketuk dua kali, scroll mouse (web/desktop).
        // Rotasi dimatikan agar utara tetap di atas.
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: MapTiles.tileUrl,
          userAgentPackageName: MapTiles.userAgentPackage,
          keepBuffer: 1,
          maxZoom: 19,
        ),
        if (widget.pathPoints.length >= 2)
          PolylineLayer(
            polylines: [
              Polyline(
                points: widget.pathPoints.map(_toLatLng).toList(),
                strokeWidth: 5,
                color: AppColors.accentGold,
                borderStrokeWidth: 1.5,
                borderColor: AppColors.primaryDarker,
              ),
            ],
          ),
        if (widget.routePoints.length >= 2)
          PolylineLayer(
            polylines: [
              Polyline(
                points: widget.routePoints.map(_toLatLng).toList(),
                strokeWidth: 4.5,
                color: AppColors.primary,
              ),
            ],
          ),
        MarkerLayer(
          markers: [
            if (userPosition != null)
              Marker(
                point: _toLatLng(userPosition),
                width: 90,
                height: 50,
                alignment: Alignment.topCenter,
                child: _UserMarker(label: widget.userLabel),
              ),
            if (widget.searchPin != null)
              Marker(
                point: _toLatLng(widget.searchPin!.point),
                width: 44,
                height: 44,
                alignment: Alignment.topCenter,
                child: Semantics(
                  label: widget.searchPin!.title,
                  child: const Icon(Icons.location_on_rounded, size: 44, color: Color(0xFFD9480F)),
                ),
              ),
            for (final marker in widget.markers)
              Marker(
                point: _toLatLng(marker.point),
                width: marker.selected ? 46 : 38,
                height: marker.selected ? 46 : 38,
                child: Semantics(
                  button: true,
                  label: marker.title,
                  child: GestureDetector(
                    onTap: marker.onTap,
                    child: _PlaceMarker(marker: marker),
                  ),
                ),
              ),
          ],
        ),
        // Atribusi wajib sesuai kebijakan tile OpenStreetMap.
        const SimpleAttributionWidget(
          source: Text(MapTiles.attribution),
          alignment: Alignment.bottomLeft,
        ),
      ],
    );
  }
}

class _UserMarker extends StatelessWidget {
  final String label;

  const _UserMarker({required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.primaryMuted,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: AppColors.userLocation,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
          ),
        ),
      ],
    );
  }
}

class _PlaceMarker extends StatelessWidget {
  final TourMapMarker marker;

  const _PlaceMarker({required this.marker});

  @override
  Widget build(BuildContext context) {
    return Container(
      // Warna kategori tetap saat dipilih; pilihan ditandai bingkai tebal.
      decoration: BoxDecoration(
        color: marker.color,
        shape: BoxShape.circle,
        border: Border.all(color: marker.selected ? AppColors.textPrimary : Colors.white, width: marker.selected ? 3 : 2),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      alignment: Alignment.center,
      child: marker.emoji != null
          ? AppEmoji(marker.emoji!, size: marker.selected ? 28 : 22)
          : Icon(marker.icon, color: Colors.white, size: marker.selected ? 22 : 18),
    );
  }
}
