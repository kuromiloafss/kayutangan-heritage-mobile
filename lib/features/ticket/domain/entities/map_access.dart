/// Hak akses fitur Maps menurut Backend Utama: hanya untuk pengguna dengan
/// tiket yang sudah dibayar dan berlaku HARI INI (ACTIVE / CHECKED_IN).
/// Aplikasi tidak menentukan hak akses sendiri — ini hasil pemeriksaan server.
class MapAccess {
  final bool granted;

  /// Tiket yang memberi akses hari ini.
  final String? ticketCode;

  /// Tiket dibayar terdekat yang belum berlaku (untuk info "berlaku pada ...").
  final DateTime? nextTicketDate;

  const MapAccess({required this.granted, this.ticketCode, this.nextTicketDate});

  static const denied = MapAccess(granted: false);
}
