import 'package:flutter/material.dart';

import '../../../../core/components/app_button.dart';
import '../../../../core/components/app_feedback.dart';
import '../../../../core/components/pattern_background.dart';
import '../../../../core/components/text_input.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final vm = context.deps.authViewModel;
    final success = await vm.register(
      name: _nameController.text,
      email: _emailController.text,
      phone: _phoneController.text,
      password: _passwordController.text,
      confirmPassword: _confirmPasswordController.text,
      languageCode: AppLanguage.currentLocale.value,
    );
    if (!mounted) return;
    if (!success) {
      AppSnackbar.error(context, vm.errorMessage ?? '');
      return;
    }

    AppSnackbar.success(
      context,
      AppLanguage.t(
        'Akun berhasil dibuat! Selamat datang.',
        'Account created successfully! Welcome.',
      ),
    );
    Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.deps.authViewModel;
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLanguage.t('Daftar Akun Baru', 'Create New Account')),
      ),
      body: PatternBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.page,
              vertical: AppSpacing.md,
            ),
            child: Form(
              key: _formKey,
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLanguage.t(
                        'Mulai Petualangan Anda',
                        'Start Your Adventure',
                      ),
                      style: AppTextStyles.heading,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppLanguage.t(
                        'Daftar untuk menikmati akses penuh peta, panduan rute, dan pembelian tiket online.',
                        'Register to enjoy full access to maps, route guide, and online tickets.',
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF757575),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    TextInput(
                      controller: _nameController,
                      hintText: AppLanguage.t('Nama Lengkap', 'Full Name'),
                      labelText: AppLanguage.t('Nama Lengkap', 'Full Name'),
                      prefixIcon: Icons.person_outline_rounded,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.name],
                      maxLength: 100,
                      validator: Validators.name,
                    ),
                    const SizedBox(height: 14),
                    TextInput(
                      controller: _emailController,
                      hintText: 'nama@email.com',
                      labelText: 'Email',
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      validator: Validators.email,
                    ),
                    const SizedBox(height: 14),
                    TextInput(
                      controller: _phoneController,
                      hintText: '08xxxxxxxxxx',
                      labelText: AppLanguage.t('Nomor Telepon', 'Phone Number'),
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      validator: Validators.phone,
                    ),
                    const SizedBox(height: 14),
                    TextInput(
                      controller: _passwordController,
                      hintText: AppLanguage.t(
                        'Minimal 8 karakter, huruf & angka',
                        'At least 8 characters, letters & numbers',
                      ),
                      labelText: AppLanguage.tr('password'),
                      prefixIcon: Icons.lock_outline_rounded,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
                      validator: Validators.newPassword,
                      suffixIcon: PasswordVisibilityToggle(
                        obscured: _obscurePassword,
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextInput(
                      controller: _confirmPasswordController,
                      hintText: AppLanguage.t(
                        'Ulangi kata sandi',
                        'Repeat password',
                      ),
                      labelText: AppLanguage.t(
                        'Konfirmasi Kata Sandi',
                        'Confirm Password',
                      ),
                      prefixIcon: Icons.lock_clock_outlined,
                      obscureText: _obscureConfirm,
                      textInputAction: TextInputAction.done,
                      validator: (value) => Validators.confirmPassword(
                        value,
                        _passwordController.text,
                      ),
                      onFieldSubmitted: (_) => _handleRegister(),
                      suffixIcon: PasswordVisibilityToggle(
                        obscured: _obscureConfirm,
                        onPressed: () =>
                            setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxxl),
                    ListenableBuilder(
                      listenable: vm,
                      builder: (context, _) => AppButton(
                        text: AppLanguage.tr('register'),
                        isLoading: vm.isSubmitting,
                        onPressed: _handleRegister,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          AppLanguage.t(
                            'Sudah punya akun? ',
                            'Already have an account? ',
                          ),
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF666666),
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                          ),
                          onPressed: () => Navigator.pushReplacementNamed(
                            context,
                            AppRoutes.login,
                          ),
                          child: Text(
                            AppLanguage.tr('login'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 60),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
