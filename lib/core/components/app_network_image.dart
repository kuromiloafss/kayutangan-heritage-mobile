import 'package:flutter/material.dart';

/// Gambar jaringan dengan placeholder loading, fallback error, dan
/// `cacheWidth` agar decoding gambar besar tidak membebani memori.
/// Mendukung juga path asset lokal (`isNetwork = false`).
class AppNetworkImage extends StatelessWidget {
  final String source;
  final bool isNetwork;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final String? semanticLabel;

  const AppNetworkImage({
    super.key,
    required this.source,
    this.isNetwork = true,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // `width: double.infinity` (kartu selebar layar) TIDAK boleh dipakai
        // langsung: Infinity.round() melempar error dan kartu gagal dirender
        // (penyebab daftar tempat per kategori tidak muncul).
        final requested = width;
        final logicalWidth = requested != null && requested.isFinite && requested > 0
            ? requested
            : (constraints.maxWidth.isFinite && constraints.maxWidth > 0 ? constraints.maxWidth : 400.0);
        final cacheWidth =
            (logicalWidth * MediaQuery.devicePixelRatioOf(context)).round().clamp(1, 4096);

        final image = isNetwork
            ? Image.network(
                source,
                width: width,
                height: height,
                fit: fit,
                cacheWidth: cacheWidth,
                semanticLabel: semanticLabel,
                loadingBuilder: (context, child, progress) => progress == null
                    ? child
                    : _Placeholder(width: width, height: height),
                errorBuilder: (_, _, _) =>
                    _Placeholder(width: width, height: height, isError: true),
              )
            : Image.asset(
                source,
                width: width,
                height: height,
                fit: fit,
                cacheWidth: cacheWidth,
                semanticLabel: semanticLabel,
                errorBuilder: (_, _, _) =>
                    _Placeholder(width: width, height: height, isError: true),
              );

        if (borderRadius == null) return image;
        return ClipRRect(borderRadius: borderRadius!, child: image);
      },
    );
  }
}

class _Placeholder extends StatelessWidget {
  final double? width;
  final double? height;
  final bool isError;

  const _Placeholder({this.width, this.height, this.isError = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      color: const Color(0xFFEDEDED),
      alignment: Alignment.center,
      child: isError
          ? const Icon(Icons.image_not_supported_outlined, color: Colors.grey)
          : const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
    );
  }
}
