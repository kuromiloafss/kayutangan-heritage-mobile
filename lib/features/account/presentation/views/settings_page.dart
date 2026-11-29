import 'package:flutter/material.dart';

import '../../../../core/components/app_feedback.dart';
import '../../../../core/components/pattern_background.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../components/logout_action.dart';

class SettingsPage extends StatelessWidget {
  static const appVersion = '1.0.0';

  const SettingsPage({super.key});

  void _showLanguageDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLanguage.tr('select_language')),
        content: RadioGroup<String>(
          groupValue: AppLanguage.currentLocale.value,
          onChanged: (value) {
            if (value == null) return;
            AppLanguage.changeLanguage(value);
            Navigator.pop(dialogContext);
          },
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<String>(title: Text('Indonesia (ID)'), value: 'id'),
              RadioListTile<String>(title: Text('English (EN)'), value: 'en'),
            ],
          ),
        ),
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLanguage.t('Tentang Aplikasi', 'About Application')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Kampung Kayutangan Heritage',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 6),
            Text(
              AppLanguage.t(
                'Versi $appVersion\n\nAplikasi penjelajahan destinasi budaya, pemesanan tiket wisata, dan navigasi peta interaktif di Kampoeng Heritage Kayutangan Malang.',
                'Version $appVersion\n\nCultural exploration, ticket booking, and interactive map navigation app for Kampoeng Heritage Kayutangan Malang.',
              ),
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF666666),
                height: 1.4,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(AppLanguage.tr('close')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isId = AppLanguage.isIndonesian;
    return Scaffold(
      appBar: AppBar(title: Text(AppLanguage.tr('settings'))),
      body: PatternBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.page,
              vertical: AppSpacing.md,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF3F6F1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.location_city_rounded,
                        size: 40,
                        color: Color(0xFF2C391E),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Kampung Kayutangan\nHeritage',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2C391E),
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppLanguage.t(
                              'Jelajah tempat, temukan\npengalaman baru.',
                              'Explore places, discover\nnew experiences.',
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                _SettingCard(
                  icon: Icons.person_outline_rounded,
                  title: AppLanguage.tr('account'),
                  subtitle: AppLanguage.t(
                    'Informasi profil',
                    'Profile information',
                  ),
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.accountInfo),
                ),
                const SizedBox(height: AppSpacing.md),
                _SettingCard(
                  icon: Icons.language_rounded,
                  title: AppLanguage.t('Bahasa', 'Language'),
                  subtitle: isId ? 'Indonesia' : 'English',
                  onTap: () => _showLanguageDialog(context),
                ),
                const SizedBox(height: 18),
                const Divider(color: Color(0xFFE5E5E5)),
                const SizedBox(height: 18),
                _SettingCard(
                  icon: Icons.help_outline_rounded,
                  title: AppLanguage.t('Bantuan', 'Help'),
                  subtitle: AppLanguage.t(
                    'Pusat bantuan dan pengaduan',
                    'Help center and inquiries',
                  ),
                  onTap: () => AppSnackbar.info(
                    context,
                    'Support: support@kayutangan.id',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _SettingCard(
                  icon: Icons.info_outline_rounded,
                  title: AppLanguage.t('Tentang aplikasi', 'About application'),
                  subtitle: AppLanguage.t(
                    'Versi $appVersion',
                    'Version $appVersion',
                  ),
                  onTap: () => _showAboutDialog(context),
                ),
                const SizedBox(height: 40),
                const LogoutButton(),
                const SizedBox(height: 70),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 24, color: const Color(0xFF333333)),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF888888),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
