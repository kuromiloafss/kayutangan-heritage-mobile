import 'dart:typed_data';

/// Foto yang dipilih pengguna untuk dilampirkan (mis. pada ulasan).
/// Domain tidak bergantung pada plugin pemilih gambar.
class FotoLampiran {
  final String name;
  final Uint8List bytes;

  const FotoLampiran({required this.name, required this.bytes});

  int get sizeBytes => bytes.length;

  /// Format dari isi file (magic bytes), bukan dari nama file.
  String? get format {
    if (bytes.length < 12) return null;
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) return 'jpg';
    if (bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47) return 'png';
    if (String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
      return 'webp';
    }
    return null;
  }

  String get contentType => switch (format) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    _ => 'image/jpeg',
  };
}
