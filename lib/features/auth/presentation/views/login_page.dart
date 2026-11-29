import 'package:flutter/material.dart';

import '../../../../core/components/app_button.dart';
import '../../../../core/components/app_feedback.dart';
import '../../../../core/components/pattern_background.dart';
import '../../../../core/components/text_input.dart';
import '../../../../core/constants/assets.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final vm = context.deps.authViewModel;
    final loggedIn = await vm.login(
      identifier: _identifierController.text,
      password: _passwordController.text,
      languageCode: AppLanguage.currentLocale.value,
    );
    if (!mounted) return;
    if (!loggedIn) {
      AppSnackbar.error(context, vm.errorMessage ?? '');
      return;
    }
    Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.deps.authViewModel;
    return Scaffold(
      body: PatternBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Form(
                  key: _formKey,
                  child: AutofillGroup(
                    child: Column(
                      children: [
                        const SizedBox(height: AppSpacing.xl),
                        Image.asset(
                          AppAssets.logoLogin,
                          width: 220,
                          fit: BoxFit.contain,
                          semanticLabel: 'Kayutangan Heritage',
                        ),
                        const SizedBox(height: 36),
                        Text(
                          AppLanguage.tr('welcome_title'),
                          style: const TextStyle(
                            fontFamily: 'serif',
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          AppLanguage.t(
                            'Masuk untuk melanjutkan perjalanan menjelajahi\nKayutangan Heritage.',
                            'Log in to continue exploring\nKayutangan Heritage.',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxxl),
                        TextInput(
                          controller: _identifierController,
                          hintText: AppLanguage.t(
                            'Email atau nomor telepon',
                            'Email or phone number',
                          ),
                          prefixIcon: Icons.mail_outline_rounded,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [
                            AutofillHints.email,
                            AutofillHints.telephoneNumber,
                          ],
                          validator: Validators.emailOrPhone,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        TextInput(
                          controller: _passwordController,
                          hintText: AppLanguage.tr('password'),
                          prefixIcon: Icons.lock_outline_rounded,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          validator: Validators.loginPassword,
                          onFieldSubmitted: (_) => _handleLogin(),
                          suffixIcon: PasswordVisibilityToggle(
                            obscured: _obscurePassword,
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        ListenableBuilder(
                          listenable: vm,
                          builder: (context, _) => AppButton(
                            text: AppLanguage.tr('login'),
                            isLoading: vm.isSubmitting,
                            onPressed: _handleLogin,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              AppLanguage.t(
                                'Belum punya akun? ',
                                "Don't have an account? ",
                              ),
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.textLink,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                              ),
                              onPressed: () => Navigator.pushReplacementNamed(
                                context,
                                AppRoutes.register,
                              ),
                              child: Text(
                                AppLanguage.tr('register'),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        // Ruang agar form tidak menimpa ilustrasi bawah.
                        const SizedBox(height: 90),
                      ],
                    ),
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
