import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/purchase_info.dart';
import '../../domain/entities/ticket.dart';

/// Header hijau "Akses Tiket Wisata" yang dipakai di Tiket Saya & Detail.
class TicketHeader extends StatelessWidget {
  final Widget? trailing;

  const TicketHeader({super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: const BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.confirmation_num_outlined,
              color: AppColors.primaryDark,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLanguage.t('Akses Tiket Wisata', 'Tour Ticket Access'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Kampoeng Heritage Kayutangan',
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// QR tiket dari token yang diterbitkan server (bukan dibuat dari data
/// klien). Bila [data] null (tiket sudah tidak berlaku) yang tampil hanya
/// keterangan — QR lama tidak ditampilkan.
class TicketQrBox extends StatelessWidget {
  final String? data;
  final double size;

  const TicketQrBox({super.key, required this.data, this.size = 110});

  @override
  Widget build(BuildContext context) {
    final qr = data;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE0E0E0)),
      ),
      child: qr == null
          ? SizedBox(
              width: size,
              height: size,
              child: Icon(Icons.qr_code_2_rounded, size: size * 0.6, color: Colors.grey.shade300, semanticLabel: 'QR tidak tersedia'),
            )
          : Semantics(
              label: 'QR tiket',
              image: true,
              child: QrImageView(
                key: const Key('ticket-qr'),
                data: qr,
                size: size,
                padding: EdgeInsets.zero,
                errorCorrectionLevel: QrErrorCorrectLevel.M,
                backgroundColor: Colors.white,
              ),
            ),
    );
  }
}

/// Baris label: nilai pada ringkasan pesanan / struk.
class SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasize;
  final bool isLast;

  const SummaryRow(this.label, this.value, {super.key, this.emphasize = false, this.isLast = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF6B6B6B))),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: emphasize ? 15 : 13,
                    fontWeight: emphasize ? FontWeight.bold : FontWeight.w600,
                    color: const Color(0xFF222222),
                  ),
                ),
              ),
            ],
          ),
          if (!isLast) ...[
            const SizedBox(height: 8),
            const Divider(color: AppColors.divider, height: 1),
          ],
        ],
      ),
    );
  }
}

/// Label status penggunaan tiket — teks jelas, tidak hanya warna.
/// Warna status tiket/transaksi (satu sumber agar konsisten di semua layar).
class TicketStatusColors {
  const TicketStatusColors._();

  static const active = Color(0xFF3F6B2A); // hijau tua
  static const reEntry = Color(0xFF2F5F9E); // biru
  static const used = Color(0xFF5F6368); // abu-abu
  static const expired = Color(0xFFB3261E); // merah
  static const cancelled = Color(0xFF8A5300); // cokelat/oranye tua
  static const pending = Color(0xFF9A6200); // kuning tua
}

/// Gaya teks status yang sama untuk semua chip status (font, ukuran, tebal,
/// tinggi baris, spasi huruf). Diturunkan dari `labelSmall` tema aplikasi.
TextStyle statusChipTextStyle(BuildContext context, Color color) =>
    (Theme.of(context).textTheme.labelSmall ?? const TextStyle()).copyWith(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      height: 1.2,
      letterSpacing: 0.3,
      color: color,
    );

/// Chip status tiket/transaksi yang konsisten: latar tonal + teks berwarna.
class TicketUsageBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;

  const TicketUsageBadge({super.key, required this.label, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 4),
          Text(label, style: statusChipTextStyle(context, color), maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

/// Baris ikon + label + nilai.
class TicketInfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final String? subValue;

  const TicketInfoRow({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    this.subValue,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.primaryDark),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 10, color: Color(0xFF888888)),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF222222),
                ),
              ),
              if (subValue != null)
                Text(
                  subValue!,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF888888),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Garis putus-putus vertikal pemisah sobekan tiket.
class DashedLinePainter extends CustomPainter {
  const DashedLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    const dashHeight = 4.0;
    const dashSpace = 4.0;
    var startY = 0.0;
    final paint = Paint()
      ..color = const Color(0xFFD6D6D6)
      ..strokeWidth = 1.2;
    while (startY < size.height) {
      canvas.drawLine(Offset(0, startY), Offset(0, startY + dashHeight), paint);
      startY += dashHeight + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Label, ikon & warna status penggunaan tiket (selalu ada teks, bukan hanya warna).
TicketUsageBadge usageBadgeFor(Ticket ticket) {
  if (ticket.canShowQr && ticket.usage == TicketUsage.checkedIn) {
    return TicketUsageBadge(
      label: AppLanguage.t('SUDAH DIPINDAI · RE-ENTRY', 'SCANNED · RE-ENTRY'),
      icon: Icons.login_rounded,
      color: TicketStatusColors.reEntry,
    );
  }
  return switch (ticket.usage) {
    TicketUsage.active => TicketUsageBadge(
      label: AppLanguage.t('AKTIF', 'ACTIVE'),
      icon: Icons.check_circle_outline_rounded,
      color: TicketStatusColors.active,
    ),
    TicketUsage.checkedIn => TicketUsageBadge(
      label: AppLanguage.t('SUDAH DIGUNAKAN', 'USED'),
      icon: Icons.history_rounded,
      color: TicketStatusColors.used,
    ),
    TicketUsage.expired => TicketUsageBadge(
      label: AppLanguage.t('KEDALUWARSA', 'EXPIRED'),
      icon: Icons.event_busy_outlined,
      color: TicketStatusColors.expired,
    ),
    TicketUsage.cancelled => TicketUsageBadge(
      label: AppLanguage.t('DIBATALKAN', 'CANCELLED'),
      icon: Icons.block_rounded,
      color: TicketStatusColors.cancelled,
    ),
  };
}

/// Nama tiket yang ditampilkan (1 tiket masuk per tanggal kunjungan).
class TicketTypeText {
  const TicketTypeText._();

  static String of(String category) => switch (category) {
    'Lokal' => AppLanguage.t('Tiket Masuk · Pengunjung Lokal', 'Entry Ticket · Local Visitor'),
    'Turis' => AppLanguage.t('Tiket Masuk · Turis', 'Entry Ticket · Tourist'),
    _ => AppLanguage.t('Tiket Masuk', 'Entry Ticket'),
  };
}

/// Teks jam kunjungan dari server, mis. "Sabtu · 07.00–22.00 WIB".
String visitHoursText(VisitHours? hours) {
  if (hours == null) return '-';
  final rentang = '${Formatters.time(hours.open)}–${Formatters.time(hours.close)} WIB';
  return hours.day == null ? rentang : '${hours.day} · $rentang';
}
