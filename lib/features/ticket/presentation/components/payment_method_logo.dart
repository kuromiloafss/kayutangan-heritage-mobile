import 'package:flutter/material.dart';

import '../../../../core/constants/colors.dart';

/// Logo resmi metode pembayaran (aset `images/payment/`, sumber & lisensi di
/// `ASSET_CREDITS.md`). Hanya identitas visual — tidak memengaruhi
/// integrasi payment gateway.
class PaymentMethodLogo extends StatelessWidget {
  final String methodCode;
  final String group;

  /// Kotak logo seragam agar daftar metode rapi (logo dipaskan tanpa distorsi).
  static const double width = 72;
  static const double height = 30;

  const PaymentMethodLogo({super.key, required this.methodCode, required this.group});

  /// Kode metode (Midtrans & DOKU) -> aset logo.
  static const _assets = {
    'qris': 'images/payment/qris.png',
    'other_qris': 'images/payment/qris.png',
    'QRIS': 'images/payment/qris.png',
    'gopay': 'images/payment/gopay.png',
    'shopeepay': 'images/payment/shopeepay.png',
    'EMONEY_SHOPEEPAY': 'images/payment/shopeepay.png',
    'bca_va': 'images/payment/bca.png',
    'VIRTUAL_ACCOUNT_BCA': 'images/payment/bca.png',
    'bni_va': 'images/payment/bni.png',
    'VIRTUAL_ACCOUNT_BNI': 'images/payment/bni.png',
    'bri_va': 'images/payment/bri.png',
    'VIRTUAL_ACCOUNT_BRI': 'images/payment/bri.png',
    'permata_va': 'images/payment/permata.png',
    'echannel': 'images/payment/mandiri.png',
    'VIRTUAL_ACCOUNT_BANK_MANDIRI': 'images/payment/mandiri.png',
    'cimb_va': 'images/payment/cimb.png',
  };

  static String? assetFor(String methodCode) => _assets[methodCode];

  /// Metode tanpa aset logo (mis. gerai retail) memakai ikon desain awal.
  static IconData fallbackIcon(String group) => switch (group) {
    'QRIS' => Icons.qr_code_2_rounded,
    'Virtual Account' => Icons.account_balance_outlined,
    'E-Wallet' => Icons.account_balance_wallet_outlined,
    'Gerai Retail' => Icons.storefront_outlined,
    _ => Icons.credit_card_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final asset = assetFor(methodCode);
    return SizedBox(
      key: Key('logo-$methodCode'),
      width: width,
      height: height,
      child: asset == null
          ? Icon(fallbackIcon(group), color: AppColors.primaryDark)
          : Image.asset(
              asset,
              fit: BoxFit.contain, // proporsi asli, tidak terdistorsi
              filterQuality: FilterQuality.medium,
              semanticLabel: 'Logo $methodCode',
              errorBuilder: (_, _, _) => Icon(fallbackIcon(group), color: AppColors.primaryDark),
            ),
    );
  }
}
