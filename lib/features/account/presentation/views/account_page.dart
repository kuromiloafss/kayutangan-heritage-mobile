import 'package:flutter/material.dart';

import '../../../../core/components/app_card.dart';
import '../../../../core/components/pattern_background.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../components/logout_action.dart';

/// Tab Akun.
class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authViewModel = context.deps.authViewModel;
    return Scaffold(
      appBar: AppBar(title: Text(AppLanguage.t('Akun', 'Account'))),
      body: PatternBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: authViewModel,
            builder: (context, _) {
              final user = authViewModel.user;
              return ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                  vertical: AppSpacing.md,
                ),
                children: [
                  ProfileHeaderCard(
                    name: (user?.name.isNotEmpty ?? false)
                        ? user!.name
                        : (user?.email ?? '-'),
                    subtitle: user?.email ?? '',
                    badge: user?.isAdmin ?? false
                        ? const StatusPill(
                            label: 'Admin',
                            dotColor: AppColors.accentGold,
                          )
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  AppCard(
                    child: Column(
                      children: [
                        _MenuItem(
                          icon: Icons.person_outline_rounded,
                          title: AppLanguage.t(
                            'Informasi Profil',
                            'Profile Information',
                          ),
                          onTap: () => Navigator.pushNamed(
                            context,
                            AppRoutes.accountInfo,
                          ),
                        ),
                        const Divider(height: 1),
                        _MenuItem(
                          icon: Icons.confirmation_num_outlined,
                          title: AppLanguage.tr('my_tickets'),
                          onTap: () =>
                              Navigator.pushNamed(context, AppRoutes.myTickets),
                        ),
                        const Divider(height: 1),
                        _MenuItem(
                          icon: Icons.settings_outlined,
                          title: AppLanguage.tr('settings'),
                          onTap: () =>
                              Navigator.pushNamed(context, AppRoutes.settings),
                        ),
                        // Fitur kamera hanya untuk admin (least privilege).
                        if (user?.isAdmin ?? false) ...[
                          const Divider(height: 1),
                          _MenuItem(
                            icon: Icons.photo_camera_outlined,
                            title: AppLanguage.t(
                              'Dokumentasi Foto Tempat',
                              'Place Photo Documentation',
                            ),
                            onTap: () => Navigator.pushNamed(
                              context,
                              AppRoutes.adminPlacePhoto,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 48),
                  const LogoutButton(),
                  const SizedBox(height: 36),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
      leading: Icon(icon, color: const Color(0xFF2E2E2E), size: 22),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Color(0xFF222222),
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: Color(0xFF888888),
        size: 20,
      ),
    );
  }
}
