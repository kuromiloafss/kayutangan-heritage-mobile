import 'package:flutter/material.dart';

/// Emoji ikon KATEGORI tempat wisata (dipilih admin, dari backend). Hanya untuk
/// kategori — navigasi, tombol, status, tiket, struk, dll. memakai ikon biasa.
///
/// Emoji digambar dari aset gambar berwarna (Noto Emoji, `images/emoji/`)
/// agar SELALU berwarna & sama di semua perangkat (emoji berbasis font bisa
/// tampil sebagai simbol hitam monokrom di sebagian Android/emulator dan
/// Flutter desktop). Emoji yang belum ada asetnya digambar sebagai teks dengan
/// font emoji berwarna sebagai cadangan.
class AppEmoji extends StatelessWidget {
  final String emoji;

  /// Sisi kotak (dp).
  final double size;

  /// Label aksesibilitas (pembaca layar tidak membacakan emoji mentah).
  final String? semanticLabel;

  const AppEmoji(this.emoji, {super.key, this.size = 20, this.semanticLabel});

  /// Aset emoji yang dibundel (nama = codepoint tanpa FE0F).
  static const _bundled = {
    '1f37d', '2615', '1f6bb', '1f54c', '1f17f', '1f3db', '1f5bc', '1f333', '1f4f7', '1f6cd', '1f381',
    '1f3e8', '1f68c', '2139', '1f3e5', '1f3e2', '1f4cd', '1f374', '1f4f8', '1f35c', '1f31f', '1f3a1',
  };

  /// Kunci aset untuk emoji (codepoint heksadesimal, tanpa variation selector).
  static String keyOf(String emoji) =>
      emoji.runes.where((c) => c != 0xFE0F && c != 0xFE0E).map((c) => c.toRadixString(16)).join('_');

  /// Path aset gambar emoji, atau null bila belum dibundel.
  static String? assetFor(String emoji) {
    final key = keyOf(emoji.trim());
    return _bundled.contains(key) ? 'images/emoji/$key.png' : null;
  }

  @override
  Widget build(BuildContext context) {
    final asset = assetFor(emoji);
    final Widget glyph = SizedBox.square(
      dimension: size,
      child: asset != null
          ? Image.asset(
              asset,
              width: size,
              height: size,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) => _EmojiText(emoji: emoji, size: size),
            )
          : _EmojiText(emoji: emoji, size: size),
    );
    return semanticLabel == null
        ? ExcludeSemantics(child: glyph)
        : Semantics(label: semanticLabel, image: true, excludeSemantics: true, child: glyph);
  }
}

class _EmojiText extends StatelessWidget {
  final String emoji;
  final double size;

  const _EmojiText({required this.emoji, required this.size});

  @override
  Widget build(BuildContext context) => Center(
    child: Text(
      emoji,
      textAlign: TextAlign.center,
      textScaler: TextScaler.noScaling,
      // Tidak mewarisi font tema (Poppins); font emoji berwarna sebagai cadangan.
      style: TextStyle(
        fontSize: size * 0.8,
        height: 1,
        inherit: false,
        color: const Color(0xFF000000),
        fontFamilyFallback: const ['Noto Color Emoji', 'Apple Color Emoji', 'Segoe UI Emoji'],
      ),
    ),
  );
}
