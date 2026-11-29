import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/components/app_feedback.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/order.dart';

/// Instruksi bayar dari payment gateway yang ditampilkan langsung di
/// aplikasi: QR QRIS atau nomor Virtual Account. Menampilkan instruksi ini
/// BUKAN bukti lunas — tiket hanya terbit setelah backend memverifikasi.
class PaymentInstructionCard extends StatelessWidget {
  final PaymentInstruction instruction;

  /// Nominal yang ditagihkan (sama dengan total pesanan dari server).
  final int amount;

  /// Membuka tautan https (simulator sandbox) di browser.
  final Future<bool> Function(String url) openLink;

  const PaymentInstructionCard({
    super.key,
    required this.instruction,
    required this.amount,
    required this.openLink,
  });

  Future<void> _copy(BuildContext context, String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      AppSnackbar.info(context, AppLanguage.t('$label disalin.', '$label copied.'));
    }
  }

  Future<void> _open(BuildContext context, String url) async {
    final opened = await openLink(url);
    if (!opened && context.mounted) {
      AppSnackbar.error(context, AppLanguage.t('Tautan tidak dapat dibuka.', 'Could not open the link.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final i = instruction;
    return Container(
      key: const Key('instruksi-pembayaran'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (i.type == PaymentInstructionType.qris) ..._qris(context, i) else ..._va(context, i),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: Text(AppLanguage.t('Nominal', 'Amount'), style: AppTextStyles.label)),
              Text(
                Formatters.currency(amount),
                key: const Key('nominal-instruksi'),
                style: AppTextStyles.sectionTitle,
              ),
            ],
          ),
          if (i.isSandbox) ...[
            const SizedBox(height: 14),
            _SandboxNote(
              instruction: i,
              onCopyQrUrl: i.qrImageUrl == null
                  ? null
                  : () => _copy(context, i.qrImageUrl!, AppLanguage.t('URL gambar QR', 'QR image URL')),
              onOpenSimulator: () => _open(context, i.simulatorUrl!),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _qris(BuildContext context, PaymentInstruction i) => [
    Text(
      AppLanguage.t('Scan QRIS', 'Scan QRIS'),
      textAlign: TextAlign.center,
      style: AppTextStyles.sectionTitle,
    ),
    const SizedBox(height: 4),
    Text(
      AppLanguage.t(
        'Buka aplikasi e-wallet atau m-banking yang mendukung QRIS, lalu scan kode di bawah.',
        'Open any QRIS-enabled e-wallet or banking app, then scan the code below.',
      ),
      textAlign: TextAlign.center,
      style: AppTextStyles.caption,
    ),
    const SizedBox(height: 12),
    Center(
      child: Semantics(
        label: AppLanguage.t('Kode QR pembayaran QRIS', 'QRIS payment QR code'),
        child: QrImageView(
          key: const Key('qr-pembayaran'),
          data: i.qrString!,
          size: 220,
          backgroundColor: Colors.white,
          errorCorrectionLevel: QrErrorCorrectLevel.M,
        ),
      ),
    ),
  ];

  List<Widget> _va(BuildContext context, PaymentInstruction i) {
    final isBill = i.type == PaymentInstructionType.bill;
    final bank = i.bank ?? '';
    return [
      Text(
        isBill
            ? AppLanguage.t('Mandiri Bill Payment', 'Mandiri Bill Payment')
            : AppLanguage.t('Virtual Account $bank', '$bank Virtual Account'),
        style: AppTextStyles.sectionTitle,
      ),
      const SizedBox(height: 4),
      Text(
        AppLanguage.t(
          'Transfer tepat sesuai nominal melalui ATM, m-banking, atau internet banking.',
          'Transfer the exact amount via ATM, mobile or internet banking.',
        ),
        style: AppTextStyles.caption,
      ),
      if (isBill && i.billerCode != null) ...[
        const SizedBox(height: 12),
        _CopyField(
          label: AppLanguage.t('Kode Perusahaan', 'Biller Code'),
          value: i.billerCode!,
          onCopy: () => _copy(context, i.billerCode!, AppLanguage.t('Kode perusahaan', 'Biller code')),
        ),
      ],
      const SizedBox(height: 12),
      _CopyField(
        key: const Key('nomor-va'),
        label: isBill ? AppLanguage.t('Kode Bayar', 'Bill Key') : AppLanguage.t('Nomor Virtual Account', 'Virtual Account Number'),
        value: i.number!,
        onCopy: () => _copy(context, i.number!, AppLanguage.t('Nomor', 'Number')),
      ),
    ];
  }
}

class _CopyField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onCopy;

  const _CopyField({super.key, required this.label, required this.value, required this.onCopy});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
    decoration: BoxDecoration(
      color: AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      border: Border.all(color: AppColors.fieldBorder),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTextStyles.label),
              const SizedBox(height: 2),
              SelectableText(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: AppColors.textPrimary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: AppLanguage.t('Salin', 'Copy'),
          onPressed: onCopy,
          icon: const Icon(Icons.copy_rounded, color: AppColors.primaryDark),
        ),
      ],
    ),
  );
}

/// Petunjuk mode sandbox: pembayaran diselesaikan di simulator resmi gateway.
class _SandboxNote extends StatelessWidget {
  final PaymentInstruction instruction;
  final VoidCallback? onCopyQrUrl;
  final VoidCallback onOpenSimulator;

  const _SandboxNote({required this.instruction, required this.onCopyQrUrl, required this.onOpenSimulator});

  @override
  Widget build(BuildContext context) {
    final qris = instruction.type == PaymentInstructionType.qris;
    return Container(
      key: const Key('catatan-sandbox'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warningSurface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.science_outlined, size: 18, color: AppColors.warning),
              const SizedBox(width: 6),
              Text(
                AppLanguage.t('Mode Sandbox (uji coba)', 'Sandbox mode (testing)'),
                style: AppTextStyles.value.copyWith(color: AppColors.warning),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            qris
                ? AppLanguage.t(
                    'Aplikasi e-wallet asli tidak bisa membayar QR sandbox. Salin URL gambar QR, buka Simulator QRIS, tempel di kolom "QR Code Image Url", lalu bayar.',
                    'Real e-wallet apps cannot pay sandbox QR codes. Copy the QR image URL, open the QRIS Simulator, paste it into "QR Code Image Url", then pay.',
                  )
                : AppLanguage.t(
                    'Bank asli tidak bisa membayar VA sandbox. Salin nomor VA, buka Simulator, tempel nomornya, lalu bayar.',
                    'Real banks cannot pay sandbox VAs. Copy the VA number, open the Simulator, paste it, then pay.',
                  ),
            style: AppTextStyles.caption.copyWith(color: AppColors.textBody, height: 1.4),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (onCopyQrUrl != null)
                OutlinedButton.icon(
                  key: const Key('btn-salin-url-qr'),
                  onPressed: onCopyQrUrl,
                  icon: const Icon(Icons.link_rounded, size: 18),
                  label: Text(AppLanguage.t('Salin URL QR', 'Copy QR URL')),
                ),
              OutlinedButton.icon(
                key: const Key('btn-buka-simulator'),
                onPressed: onOpenSimulator,
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: Text(AppLanguage.t('Buka Simulator', 'Open Simulator')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
