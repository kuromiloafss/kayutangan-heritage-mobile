import 'package:flutter/material.dart';

import '../../../../core/components/app_button.dart';
import '../../../../core/components/app_card.dart';
import '../../../../core/components/app_feedback.dart';
import '../../../../core/components/pattern_background.dart';
import '../../../../core/components/phone_number_field.dart';
import '../../../../core/components/state_views.dart';
import '../../../../core/components/text_input.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../viewmodels/profile_view_model.dart';

class EditAccountPage extends StatefulWidget {
  const EditAccountPage({super.key});

  @override
  State<EditAccountPage> createState() => _EditAccountPageState();
}

class _EditAccountPageState extends State<EditAccountPage> {
  late final ProfileViewModel _vm = context.deps.profileViewModel;
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = PhoneNumberController();
  final _birthDateController = TextEditingController();
  final _domicileController = TextEditingController();
  DateTime? _birthDate;
  bool _initialized = false;
  String _initialPhone = '';

  /// Nomor tidak diubah (termasuk akun lama 08… = +62…): tidak dikirim.
  bool get _phoneUnchanged {
    final awal = PhoneNumberController.dariNomor(_initialPhone);
    final sama =
        awal.negara == _phoneController.negara &&
        awal.teks.text.trim() == _phoneController.teks.text.trim();
    awal.dispose();
    return sama;
  }
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    _fillFromProfile();
    if (!_initialized) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await _vm.ambilDataProfil();
        if (mounted) setState(_fillFromProfile);
      });
    }
  }

  void _fillFromProfile() {
    final profile = _vm.profil;
    if (profile == null || _initialized) return;
    _nameController.text = profile.name;
    _emailController.text = profile.email;
    _phoneController.isiDari(profile.phone);
    _initialPhone = profile.phone;
    _birthDate = profile.birthDate;
    _birthDateController.text = profile.birthDate == null
        ? ''
        : Formatters.date(profile.birthDate!);
    _domicileController.text = profile.domicile;
    _initialized = true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _birthDateController.dispose();
    _domicileController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 20),
      firstDate: DateTime(1920),
      lastDate: now,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            onSurface: AppColors.textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      _birthDate = picked;
      _birthDateController.text = Formatters.date(picked);
      _dirty = true;
    });
  }

  Future<void> _handleSave() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final saved = await _vm.ubahDataProfil(
      name: _nameController.text,
      email: _emailController.text,
      // Tidak diubah -> tidak dikirim (server mempertahankan nomor & klasifikasi).
      phone: _phoneUnchanged
          ? ''
          : (_phoneController.e164 ?? _phoneController.teks.text),
      birthDate: _birthDate,
      domicile: _domicileController.text,
    );
    if (!mounted) return;
    if (!saved) {
      AppSnackbar.error(
        context,
        _vm.errorMessage ??
            AppLanguage.t(
              'Profil tidak dapat disimpan',
              'Profile could not be saved',
            ),
      );
      return;
    }
    AppSnackbar.success(
      context,
      AppLanguage.t(
        'Perubahan akun berhasil disimpan!',
        'Account changes saved!',
      ),
    );
    setState(() => _dirty = false);
    Navigator.pop(context);
  }

  Future<void> _confirmDiscard() async {
    final discard = await AppDialogs.confirm(
      context,
      title: AppLanguage.t('Buang Perubahan?', 'Discard Changes?'),
      message: AppLanguage.t(
        'Perubahan yang belum disimpan akan hilang.',
        'Unsaved changes will be lost.',
      ),
      confirmLabel: AppLanguage.t('Buang', 'Discard'),
      isDestructive: true,
    );
    if (discard && mounted) {
      setState(() => _dirty = false);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(AppLanguage.t('Edit Informasi Akun', 'Edit Account')),
        ),
        body: PatternBackground(
          child: SafeArea(
            child: ListenableBuilder(
              listenable: _vm,
              builder: (context, _) {
                if (!_initialized) {
                  return _vm.hasError
                      ? ErrorStateView(
                          message: _vm.errorMessage ?? '',
                          onRetry: _vm.ambilDataProfil,
                        )
                      : const LoadingStateView();
                }
                return _buildForm();
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    void markDirty(String _) {
      // setState agar PopScope.canPop ikut diperbarui.
      if (!_dirty) setState(() => _dirty = true);
    }

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ProfileHeaderCard(
              name: _vm.profil?.displayName ?? '',
              subtitle: AppLanguage.t('Ubah profil', 'Edit profile'),
              badge: StatusPill(label: AppLanguage.t('Akun Aktif', 'Active')),
            ),
            const SizedBox(height: 18),
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextInput(
                    controller: _nameController,
                    labelText: AppLanguage.t('Nama Lengkap', 'Full Name'),
                    hintText: AppLanguage.t('Nama Lengkap', 'Full Name'),
                    prefixIcon: Icons.person_outline_rounded,
                    textCapitalization: TextCapitalization.words,
                    maxLength: 100,
                    validator: Validators.name,
                    onChanged: markDirty,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextInput(
                    controller: _emailController,
                    labelText: 'Email',
                    hintText: 'nama@email.com',
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: Validators.email,
                    onChanged: markDirty,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PhoneNumberField(
                    key: const Key('edit-phone'),
                    controller: _phoneController,
                    isRequired: false,
                    // Nomor lama (mis. 08…) yang tidak diubah tetap boleh.
                    lewatiValidasi: () => _phoneUnchanged,
                    onChanged: markDirty,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextInput(
                    controller: _birthDateController,
                    labelText: AppLanguage.t('Tanggal Lahir', 'Date of Birth'),
                    hintText: AppLanguage.t('Pilih tanggal', 'Select date'),
                    prefixIcon: Icons.calendar_today_outlined,
                    readOnly: true,
                    onTap: _pickBirthDate,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextInput(
                    controller: _domicileController,
                    labelText: AppLanguage.t('Domisili', 'Domicile'),
                    hintText: AppLanguage.t('Kota domisili', 'City'),
                    prefixIcon: Icons.location_on_outlined,
                    textCapitalization: TextCapitalization.words,
                    maxLength: 100,
                    onChanged: markDirty,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 36),
            AppButton(
              text: AppLanguage.tr('save_changes'),
              height: 50,
              isLoading: _vm.isSaving,
              onPressed: _handleSave,
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}
