import 'package:flutter/material.dart';

import '../localization/app_language.dart';
import 'app_network_image.dart';

/// Galeri foto layar penuh: geser kiri/kanan antar foto, pinch-to-zoom,
/// double tap untuk memperbesar/memperkecil, geser saat diperbesar, dan
/// tombol tutup. Foto berasal dari URL Backend Utama (tidak ada gambar dummy).
class PhotoGalleryViewer extends StatefulWidget {
  final List<String> images;
  final int initialIndex;
  final String title;

  /// false = path asset lokal (mode tanpa backend).
  final bool isNetwork;

  const PhotoGalleryViewer({super.key, required this.images, this.initialIndex = 0, this.title = '', this.isNetwork = true});

  /// Membuka galeri layar penuh di atas halaman saat ini.
  static Future<void> open(
    BuildContext context, {
    required List<String> images,
    int initialIndex = 0,
    String title = '',
    bool isNetwork = true,
  }) {
    if (images.isEmpty) return Future.value();
    return Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black,
        pageBuilder: (_, _, _) => PhotoGalleryViewer(
          images: images,
          initialIndex: initialIndex.clamp(0, images.length - 1),
          title: title,
          isNetwork: isNetwork,
        ),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  State<PhotoGalleryViewer> createState() => _PhotoGalleryViewerState();
}

class _PhotoGalleryViewerState extends State<PhotoGalleryViewer> {
  late final PageController _controller = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  /// Saat foto diperbesar, geser dipakai untuk menggeser foto (bukan pindah halaman).
  bool _zoomed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.images.length;
    return Scaffold(
      key: const Key('galeri-layar-penuh'),
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            key: const Key('galeri-pageview'),
            controller: _controller,
            physics: _zoomed ? const NeverScrollableScrollPhysics() : const PageScrollPhysics(),
            itemCount: total,
            onPageChanged: (i) => setState(() {
              _index = i;
              _zoomed = false;
            }),
            itemBuilder: (context, i) => _ZoomablePhoto(
              key: ValueKey('foto-penuh-$i'),
              source: widget.images[i],
              isNetwork: widget.isNetwork,
              semanticLabel: AppLanguage.t(
                'Foto ${i + 1} dari $total ${widget.title}',
                'Photo ${i + 1} of $total ${widget.title}',
              ),
              onZoomChanged: (zoomed) {
                if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    key: const Key('btn-tutup-galeri'),
                    tooltip: AppLanguage.t('Tutup', 'Close'),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_index + 1} / $total',
                      key: const Key('galeri-penunjuk'),
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Satu foto yang bisa di-pinch / double tap untuk zoom dan digeser saat diperbesar.
class _ZoomablePhoto extends StatefulWidget {
  final String source;
  final bool isNetwork;
  final String semanticLabel;
  final ValueChanged<bool> onZoomChanged;

  const _ZoomablePhoto({
    super.key,
    required this.source,
    required this.isNetwork,
    required this.semanticLabel,
    required this.onZoomChanged,
  });

  @override
  State<_ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<_ZoomablePhoto> with SingleTickerProviderStateMixin {
  static const double _doubleTapScale = 2.5;

  final TransformationController _transform = TransformationController();
  late final AnimationController _animation = AnimationController(vsync: this, duration: const Duration(milliseconds: 220))
    ..addListener(() {
      final tween = _tween;
      if (tween != null) _transform.value = tween.evaluate(_animation);
    });
  Matrix4Tween? _tween;
  TapDownDetails? _doubleTapDetails;

  bool get _isZoomed => _transform.value.getMaxScaleOnAxis() > 1.01;

  @override
  void initState() {
    super.initState();
    _transform.addListener(() => widget.onZoomChanged(_isZoomed));
  }

  @override
  void dispose() {
    _animation.dispose();
    _transform.dispose();
    super.dispose();
  }

  void _animateTo(Matrix4 target) {
    _tween = Matrix4Tween(begin: _transform.value, end: target);
    _animation.forward(from: 0);
  }

  /// Double tap: perbesar di titik yang ditekan, atau kembali ke ukuran awal.
  void _onDoubleTap() {
    if (_isZoomed) {
      _animateTo(Matrix4.identity());
      return;
    }
    final position = _doubleTapDetails?.localPosition ?? Offset.zero;
    final target = Matrix4.identity()
      ..translateByDouble(-position.dx * (_doubleTapScale - 1), -position.dy * (_doubleTapScale - 1), 0, 1)
      ..scaleByDouble(_doubleTapScale, _doubleTapScale, 1, 1);
    _animateTo(target);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (details) => _doubleTapDetails = details,
      onDoubleTap: _onDoubleTap,
      child: InteractiveViewer(
        transformationController: _transform,
        minScale: 1,
        maxScale: 5,
        child: Center(
          child: AppNetworkImage(
            source: widget.source,
            isNetwork: widget.isNetwork,
            fit: BoxFit.contain,
            semanticLabel: widget.semanticLabel,
          ),
        ),
      ),
    );
  }
}
