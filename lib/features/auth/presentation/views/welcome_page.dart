import 'package:flutter/material.dart';

import '../../../../core/components/app_button.dart';
import '../../../../core/components/pattern_background.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../components/language_switcher.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PatternBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.page,
                vertical: AppSpacing.lg,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - AppSpacing.xxxl,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      const Align(
                        alignment: Alignment.topRight,
                        child: LanguageSwitcher(),
                      ),
                      const Spacer(),
                      Container(
                        width: 84,
                        height: 84,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryDarker,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.location_city_rounded,
                          size: 46,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      const Text(
                        'Kampoeng Heritage\nKayutangan',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textHeading,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        AppLanguage.tr('welcome_subtitle'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF6B6B6B),
                          height: 1.45,
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(height: AppSpacing.xxl),
                      AppButton(
                        text: AppLanguage.tr('login'),
                        onPressed: () =>
                            Navigator.pushNamed(context, AppRoutes.login),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppButton(
                        text: AppLanguage.tr('register'),
                        variant: AppButtonVariant.outline,
                        onPressed: () =>
                            Navigator.pushNamed(context, AppRoutes.register),
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
