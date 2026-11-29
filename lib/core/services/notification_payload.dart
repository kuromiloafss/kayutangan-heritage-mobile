/// Jenis notifikasi yang dikenali aplikasi.
enum NotificationType { ticket, payment, place, general }

/// Payload notifikasi yang sudah di-parse dari `RemoteMessage.data`.
///
/// Kontrak payload yang diusulkan untuk backend (lihat
/// `docs/BACKEND_INTEGRATION.md`):
/// ```json
/// { "type": "ticket|payment|place|general", "target_id": "KH-123", }
/// ```
/// Payload hanya boleh berisi ID, bukan data sensitif.
class NotificationPayload {
  final NotificationType type;
  final String? targetId;
  final String? title;
  final String? body;

  const NotificationPayload({
    required this.type,
    this.targetId,
    this.title,
    this.body,
  });

  factory NotificationPayload.fromMessage({
    required Map<String, dynamic> data,
    String? title,
    String? body,
  }) {
    final rawType = data['type']?.toString().toLowerCase().trim();
    final type = switch (rawType) {
      'ticket' => NotificationType.ticket,
      'payment' => NotificationType.payment,
      'place' => NotificationType.place,
      _ => NotificationType.general,
    };
    final rawTarget = data['target_id']?.toString().trim();
    return NotificationPayload(
      type: type,
      targetId: _sanitizeId(rawTarget),
      title: title,
      body: body,
    );
  }

  /// Hanya izinkan ID alfanumerik sederhana agar payload tidak dipakai
  /// untuk menyuntikkan route/argumen sembarang.
  static String? _sanitizeId(String? value) {
    if (value == null || value.isEmpty || value.length > 64) return null;
    return RegExp(r'^[A-Za-z0-9_\-]+$').hasMatch(value) ? value : null;
  }
}
