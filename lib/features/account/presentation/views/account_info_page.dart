import 'package:flutter/material.dart';

import '../../../../core/components/app_button.dart';
import '../../../../core/components/app_card.dart';
import '../../../../core/components/pattern_background.dart';
import '../../../../core/components/state_views.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/profile.dart';
import '../viewmodels/profile_view_model.dart';

class AccountInfoPage extends StatefulWidget {
  const AccountInfoPage({super.key});

  @override
  State<AccountInfoPage> createState() => _AccountInfoPageState();
}

class _AccountInfoPageState extends State<AccountInfoPage> {
  late final ProfileViewModel _vm = context.deps.profileViewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _vm.ambilDataProfil());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLanguage.t('Informasi Akun', 'Account Information')),
      ),
      body: PatternBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: _vm,
            builder: (context, _) {
              final profile = _vm.profil;
              if (profile == null) {
                return _vm.hasError
                    ? ErrorStateView(
                        message: _vm.errorMessage ?? '',
                        onRetry: _vm.ambilDataProfil,
                      )
                    : const LoadingStateView();
              }
              return _buildContent(profile);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildContent(Profile profile) {
    final notSet = AppLanguage.t('Belum diisi', 'Not set');
    final birthDate = profile.birthDate;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      child: Column(
        children: [
          ProfileHeaderCard(
            name: profile.displayName,
            subtitle: profile.email,
            badge: StatusPill(label: AppLanguage.t('Akun Aktif', 'Active')),
          ),
          const SizedBox(height: 18),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.person_outline_rounded,
                        size: 20,
                        color: Color(0xFF333333),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        AppLanguage.t(
                          'Informasi Profil',
                          'Profile Information',
                        ),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF222222),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),
                _DetailItem(
                  icon: Icons.person_outline_rounded,
                  label: AppLanguage.t('Nama Lengkap', 'Full Name'),
                  value: profile.name.isEmpty ? notSet : profile.name,
                ),
                const _ItemDivider(),
                _DetailItem(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: profile.email,
                ),
                const _ItemDivider(),
                _DetailItem(
                  icon: Icons.phone_outlined,
                  label: AppLanguage.t('Nomor Telepon', 'Phone Number'),
                  value: profile.phone.isEmpty ? notSet : profile.phone,
                ),
                const _ItemDivider(),
                _DetailItem(
                  icon: Icons.calendar_today_outlined,
                  label: AppLanguage.t('Tanggal Lahir', 'Date of Birth'),
                  value: birthDate == null
                      ? notSet
                      : Formatters.date(birthDate),
                ),
                const _ItemDivider(),
                _DetailItem(
                  icon: Icons.location_on_outlined,
                  label: AppLanguage.t('Domisili', 'Domicile'),
                  value: profile.domicile.isEmpty ? notSet : profile.domicile,
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
          const SizedBox(height: 36),
          AppButton(
            text: AppLanguage.t('Edit Informasi Akun', 'Edit Account Info'),
            icon: Icons.edit_outlined,
            variant: AppButtonVariant.outline,
            height: 48,
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.editAccount),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}

class _DetailItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 22, color: const Color(0xFF444444)),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.label),
                const SizedBox(height: 2),
                Text(value, style: AppTextStyles.value),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemDivider extends StatelessWidget {
  const _ItemDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 18),
      child: Divider(height: 1),
    );
  }
}
