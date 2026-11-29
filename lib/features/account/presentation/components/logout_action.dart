import 'package:flutter/material.dart';

import '../../../../core/components/app_button.dart';
import '../../../../core/components/app_feedback.dart';
import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/routing/app_routes.dart';

/// Konfirmasi lalu logout: hapus sesi aman & state pengguna, kembali ke
/// halaman login tanpa riwayat navigasi.
Future<void> confirmAndLogout(BuildContext context) async {
  final confirmed = await AppDialogs.confirm(
    context,
    title: AppLanguage.t('Keluar Akun', 'Log Out'),
    message: AppLanguage.t(
      'Apakah Anda yakin ingin keluar dari akun ini?',
      'Are you sure you want to log out from this account?',
    ),
    confirmLabel: AppLanguage.tr('logout'),
    isDestructive: true,
  );
  if (!confirmed || !context.mounted) return;

  final deps = context.deps;
  await deps.logout();
  if (!context.mounted) return;
  Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
}

class LogoutButton extends StatelessWidget {
  const LogoutButton({super.key});

  @override
  Widget build(BuildContext context) {
    return AppButton(
      text: AppLanguage.tr('logout'),
      icon: Icons.logout_rounded,
      variant: AppButtonVariant.danger,
      height: 50,
      onPressed: () => confirmAndLogout(context),
    );
  }
}
