import 'package:flutter/material.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/localization/app_language.dart';
import '../../domain/entities/jadwal_operasional.dart';
import '../../domain/entities/place.dart';

const _namaHari = ['', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

String teksAturan(AturanJam aturan) {
  if (aturan.tutup) return AppLanguage.t('Tutup', 'Closed');
  if (aturan.buka24Jam) return AppLanguage.t('Buka 24 jam', 'Open 24 hours');
  final lewat = aturan.lewatTengahMalam ? ' (+1)' : '';
  return '${aturan.jamBuka} – ${aturan.jamTutup}$lewat';
}

/// Badge Buka / Akan Tutup / Tutup / belum tersedia.
class OperationalStatusBadge extends StatelessWidget {
  final StatusOperasional status;
  final bool compact;

  const OperationalStatusBadge({super.key, required this.status, this.compact = false});

  static ({Color bg, Color fg}) colors(StatusBuka status) => switch (status) {
    StatusBuka.buka => (bg: const Color(0xFFE7F5EC), fg: const Color(0xFF1E7B45)),
    StatusBuka.akanTutup => (bg: const Color(0xFFFFF4DE), fg: const Color(0xFFA15C00)),
    StatusBuka.tutup => (bg: const Color(0xFFFDE8EA), fg: const Color(0xFFB4232F)),
    StatusBuka.tidakDiketahui => (bg: const Color(0xFFF0F0F0), fg: const Color(0xFF6B6B6B)),
  };

  @override
  Widget build(BuildContext context) {
    final c = colors(status.status);
    return Semantics(
      label: '${status.label}. ${status.keterangan}',
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 8, vertical: compact ? 2 : 3),
        decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(20)),
        child: Text(
          status.label,
          style: TextStyle(fontSize: compact ? 10 : 11, fontWeight: FontWeight.w700, color: c.fg),
        ),
      ),
    );
  }
}

/// Bagian "Jam Operasional" di detail tempat: status saat ini, jadwal
/// mingguan, jadwal khusus, dan catatan. Menangani data yang belum tersedia.
class OperationalHoursSection extends StatelessWidget {
  final Place place;

  const OperationalHoursSection({super.key, required this.place});

  @override
  Widget build(BuildContext context) {
    final status = place.statusOperasional;
    final jadwal = place.jadwal;
    const muted = TextStyle(fontSize: 12, color: AppColors.textSecondary);
    const body = TextStyle(fontSize: 12, color: AppColors.textBody);

    if ((jadwal == null || jadwal.kosong) && status == null) {
      // Data lama / mode mock: tampilkan teks apa adanya.
      return Text(place.operationalHours, style: body);
    }

    return Column(
      key: const ValueKey('jam-operasional'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (status != null)
          Row(
            children: [
              OperationalStatusBadge(status: status),
              const SizedBox(width: 8),
              Expanded(child: Text(status.keterangan, style: body)),
            ],
          ),
        if (status?.jadwalKhusus != null) ...[
          const SizedBox(height: 4),
          Text('${AppLanguage.t('Hari ini', 'Today')}: ${status!.jadwalKhusus}', style: muted),
        ],
        if (jadwal != null && !jadwal.kosong) ...[
          const SizedBox(height: 10),
          for (var hari = 1; hari <= 7; hari++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  SizedBox(width: 72, child: Text(_namaHari[hari], style: muted)),
                  Expanded(
                    child: Text(
                      jadwal.untukHari(hari) == null
                          ? AppLanguage.t('Belum diatur', 'Not set')
                          : teksAturan(jadwal.untukHari(hari)!),
                      style: jadwal.untukHari(hari)?.tutup == true
                          ? body.copyWith(color: const Color(0xFFB4232F))
                          : body,
                    ),
                  ),
                ],
              ),
            ),
          if (jadwal.khusus.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(AppLanguage.t('Jadwal khusus', 'Special hours'), style: body.copyWith(fontWeight: FontWeight.w700)),
            for (final k in jadwal.khusus)
              Text(
                '${k.tanggal.day}/${k.tanggal.month}/${k.tanggal.year}: ${teksAturan(k)}'
                '${k.keterangan == null ? '' : ' — ${k.keterangan}'}',
                style: muted,
              ),
          ],
        ],
        if (jadwal?.catatan != null) ...[
          const SizedBox(height: 6),
          Text('${AppLanguage.t('Catatan', 'Note')}: ${jadwal!.catatan}', style: muted),
        ],
        const SizedBox(height: 4),
        Text(AppLanguage.t('Waktu: WIB (Asia/Jakarta)', 'Time zone: WIB (Asia/Jakarta)'), style: muted.copyWith(fontSize: 10)),
      ],
    );
  }
}
