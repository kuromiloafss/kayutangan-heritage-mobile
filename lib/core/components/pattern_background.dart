import 'package:flutter/material.dart';

import '../constants/assets.dart';

/// Latar dengan watermark pola rumah heritage di bagian bawah layar —
/// identitas visual yang sebelumnya disalin di ±12 halaman.
class PatternBackground extends StatelessWidget {
  final Widget child;
  final double opacity;

  const PatternBackground({
    super.key,
    required this.child,
    this.opacity = 0.85,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: IgnorePointer(
            child: Opacity(
              opacity: opacity,
              child: Image.asset(
                AppAssets.pattern,
                fit: BoxFit.fitWidth,
                // Gambar dekoratif: tidak perlu dibaca screen reader.
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}
