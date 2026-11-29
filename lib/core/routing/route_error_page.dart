import 'package:flutter/material.dart';

import '../components/state_views.dart';
import '../localization/app_language.dart';
import 'app_routes.dart';

/// Halaman fallback untuk route tidak dikenal atau akses ditolak.
class RouteErrorPage extends StatelessWidget {
  final bool _accessDenied;

  const RouteErrorPage.notFound({super.key}) : _accessDenied = false;

  const RouteErrorPage.accessDenied({super.key}) : _accessDenied = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: EmptyStateView(
        icon: _accessDenied
            ? Icons.lock_outline_rounded
            : Icons.explore_off_outlined,
        title: _accessDenied
            ? AppLanguage.t('Akses Ditolak', 'Access Denied')
            : AppLanguage.t('Halaman Tidak Ditemukan', 'Page Not Found'),
        message: _accessDenied
            ? AppLanguage.t(
                'Fitur ini hanya tersedia untuk admin.',
                'This feature is only available for admins.',
              )
            : AppLanguage.t(
                'Halaman yang Anda tuju tidak tersedia.',
                'The page you are looking for is unavailable.',
              ),
        actionLabel: AppLanguage.t('Kembali ke Beranda', 'Back to Home'),
        onAction: () =>
            Navigator.of(context)
                .pushNamedAndRemoveUntil(AppRoutes.home, (_) => false),
      ),
    );
  }
}
