/// Jam operasional terjadwal sebuah tempat (data dari Backend Utama).
///
/// Status Buka/Tutup dihitung server berdasarkan waktu Asia/Jakarta agar
/// Web & Flutter selalu konsisten.
class AturanJam {
  final bool tutup;
  final bool buka24Jam;

  /// "HH:mm"; null bila [tutup] atau [buka24Jam].
  final String? jamBuka;
  final String? jamTutup;

  const AturanJam({
    required this.tutup,
    required this.buka24Jam,
    this.jamBuka,
    this.jamTutup,
  });

  /// Jam tutup lebih awal dari jam buka = tutup melewati tengah malam.
  bool get lewatTengahMalam =>
      !tutup && !buka24Jam && jamBuka != null && jamTutup != null && jamTutup!.compareTo(jamBuka!) <= 0;
}

class JadwalHarian extends AturanJam {
  /// 1 = Senin ... 7 = Minggu (ISO-8601).
  final int hari;

  const JadwalHarian({
    required this.hari,
    required super.tutup,
    required super.buka24Jam,
    super.jamBuka,
    super.jamTutup,
  });
}

class JadwalKhusus extends AturanJam {
  final DateTime tanggal;
  final String? keterangan;

  const JadwalKhusus({
    required this.tanggal,
    required super.tutup,
    required super.buka24Jam,
    super.jamBuka,
    super.jamTutup,
    this.keterangan,
  });
}

class JadwalOperasional {
  final List<JadwalHarian> mingguan;
  final List<JadwalKhusus> khusus;

  /// Catatan teks lama (fallback bila jadwal terstruktur belum diisi).
  final String? catatan;

  const JadwalOperasional({
    this.mingguan = const [],
    this.khusus = const [],
    this.catatan,
  });

  bool get kosong => mingguan.isEmpty && khusus.isEmpty;

  JadwalHarian? untukHari(int hari) {
    for (final item in mingguan) {
      if (item.hari == hari) return item;
    }
    return null;
  }
}

enum StatusBuka { buka, akanTutup, tutup, tidakDiketahui }

class StatusOperasional {
  final StatusBuka status;

  /// "Buka" / "Akan Tutup" / "Tutup" / "Jam belum tersedia".
  final String label;

  /// Mis. "Buka hingga 21:00", "Tutup 30 menit lagi", "Buka besok 08:00".
  final String keterangan;
  final String? jadwalKhusus;

  const StatusOperasional({
    required this.status,
    required this.label,
    required this.keterangan,
    this.jadwalKhusus,
  });

  bool get sedangBuka => status == StatusBuka.buka || status == StatusBuka.akanTutup;

  static const tidakDiketahui = StatusOperasional(
    status: StatusBuka.tidakDiketahui,
    label: 'Jam belum tersedia',
    keterangan: 'Jam operasional belum tersedia.',
  );
}
