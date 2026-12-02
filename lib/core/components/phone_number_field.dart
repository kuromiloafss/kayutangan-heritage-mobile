import 'package:country_flags/country_flags.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' hide TextInput;

import '../constants/colors.dart';
import '../localization/app_language.dart';
import '../utils/country_dial_codes.dart';
import '../utils/validators.dart';
import 'text_input.dart';

/// State input nomor telepon: negara terpilih + nomor lokal yang diketik.
/// Nomor yang dikirim ke backend = [e164] (format internasional).
class PhoneNumberController extends ChangeNotifier {
  CountryDialCode _negara;
  final TextEditingController teks;

  PhoneNumberController({CountryDialCode? negara, String nomor = ''})
    : _negara = negara ?? CountryDialCodes.indonesia,
      teks = TextEditingController(text: nomor);

  /// Mengisi dari nomor tersimpan (E.164 atau format lama 08…).
  factory PhoneNumberController.dariNomor(String nomorTersimpan) {
    final (negara, lokal) = CountryDialCodes.pisahkan(nomorTersimpan);
    return PhoneNumberController(negara: negara, nomor: lokal);
  }

  CountryDialCode get negara => _negara;

  set negara(CountryDialCode value) {
    if (value == _negara) return;
    _negara = value;
    notifyListeners();
  }

  void isiDari(String nomorTersimpan) {
    final (negara, lokal) = CountryDialCodes.pisahkan(nomorTersimpan);
    _negara = negara;
    teks.text = lokal;
    notifyListeners();
  }

  bool get kosong => teks.text.trim().isEmpty;

  NomorInternasional get hasil => CountryDialCodes.gabungkan(_negara, teks.text);

  /// Nomor E.164 (mis. +6281234567890) atau null bila tidak valid.
  String? get e164 => hasil.e164;

  @override
  void dispose() {
    teks.dispose();
    super.dispose();
  }
}

/// Kolom nomor telepon dengan pemilih kode negara (bendera + kode) di kiri.
/// Default Indonesia (+62). Pengguna tidak perlu mengetik kode negara.
class PhoneNumberField extends StatefulWidget {
  final PhoneNumberController controller;
  final String? labelText;
  final bool isRequired;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;

  /// Validasi tambahan sebelum validasi format (mis. "nomor tidak diubah").
  final bool Function()? lewatiValidasi;

  const PhoneNumberField({
    super.key,
    required this.controller,
    this.labelText,
    this.isRequired = true,
    this.textInputAction,
    this.onChanged,
    this.lewatiValidasi,
  });

  @override
  State<PhoneNumberField> createState() => _PhoneNumberFieldState();
}

class _PhoneNumberFieldState extends State<PhoneNumberField> {
  PhoneNumberController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _c.addListener(_rebuild);
  }

  @override
  void didUpdateWidget(covariant PhoneNumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_rebuild);
      widget.controller.addListener(_rebuild);
    }
  }

  @override
  void dispose() {
    _c.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _onChanged(String value) {
    // Nomor lengkap ditempel ("+60…"/"00…"): pindahkan kode negaranya ke
    // pemilih agar tidak tergandakan di kolom.
    final v = value.trim();
    if (v.startsWith('+') || v.startsWith('00')) {
      final negara = CountryDialCodes.negaraDariNomor(v.startsWith('00') ? '+${v.substring(2)}' : v);
      if (negara != null) {
        final (_, lokal) = CountryDialCodes.pisahkan(v.startsWith('00') ? '+${v.substring(2)}' : v);
        _c.negara = negara;
        _c.teks.value = TextEditingValue(
          text: lokal,
          selection: TextSelection.collapsed(offset: lokal.length),
        );
      }
    }
    widget.onChanged?.call(_c.teks.text);
  }

  String? _validate(String? value) {
    if ((value ?? '').trim().isEmpty) {
      return widget.isRequired
          ? AppLanguage.t('Nomor telepon wajib diisi', 'Phone number is required')
          : null;
    }
    if (widget.lewatiValidasi?.call() ?? false) return null;
    final hasil = _c.hasil;
    if (hasil.ok) return null;
    if (hasil.hasil.pesan == 'tidak_valid' || hasil.hasil.pesan == 'tanpa_kode') {
      return AppLanguage.t(
        'Nomor telepon tidak valid untuk ${_c.negara.dialLabel}',
        'Invalid phone number for ${_c.negara.dialLabel}',
      );
    }
    return Validators.phoneError(hasil.hasil);
  }

  Future<void> _pilihNegara() async {
    FocusScope.of(context).unfocus();
    final dipilih = await showModalBottomSheet<CountryDialCode>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _CountryPickerSheet(terpilih: _c.negara),
    );
    if (dipilih != null) {
      _c.negara = dipilih;
      widget.onChanged?.call(_c.teks.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextInput(
      controller: _c.teks,
      hintText: '812 3456 7890',
      labelText: widget.labelText ?? AppLanguage.t('Nomor Telepon', 'Phone Number'),
      keyboardType: TextInputType.phone,
      textInputAction: widget.textInputAction,
      autofillHints: const [AutofillHints.telephoneNumberNational],
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s\-().]')),
        LengthLimitingTextInputFormatter(20),
      ],
      validator: _validate,
      onChanged: _onChanged,
      prefix: _CountryButton(negara: _c.negara, onTap: _pilihNegara),
    );
  }
}

/// Bendera negara (gambar vektor; selalu berwarna di semua perangkat).
class CountryFlagIcon extends StatelessWidget {
  final String iso;
  final double width;

  const CountryFlagIcon(this.iso, {super.key, this.width = 24});

  @override
  Widget build(BuildContext context) {
    return CountryFlag.fromCountryCode(
      iso,
      theme: ImageTheme(
        width: width,
        height: width * 2 / 3,
        shape: const RoundedRectangle(3),
      ),
    );
  }
}

class _CountryButton extends StatelessWidget {
  final CountryDialCode negara;
  final VoidCallback onTap;

  const _CountryButton({required this.negara, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppLanguage.t(
        'Kode negara ${negara.dialLabel} ${negara.nameId}',
        'Country code ${negara.dialLabel} ${negara.nameEn}',
      ),
      child: InkWell(
        key: const Key('pilih-kode-negara'),
        onTap: onTap,
        borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.only(left: 14, right: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                negara.dialLabel,
                key: const Key('kode-negara-terpilih'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 6),
              CountryFlagIcon(negara.iso, key: Key('bendera-${negara.iso}'), width: 22),
              const Icon(Icons.arrow_drop_down_rounded, color: AppColors.textSecondary, size: 20),
              Container(
                width: 1,
                height: 22,
                margin: const EdgeInsets.only(left: 4),
                color: AppColors.fieldBorder,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountryPickerSheet extends StatefulWidget {
  final CountryDialCode terpilih;

  const _CountryPickerSheet({required this.terpilih});

  @override
  State<_CountryPickerSheet> createState() => _CountryPickerSheetState();
}

class _CountryPickerSheetState extends State<_CountryPickerSheet> {
  final _cari = TextEditingController();
  List<CountryDialCode> _hasil = CountryDialCodes.semua;

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isId = AppLanguage.currentLocale.value == 'id';
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scroll) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.fieldBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      AppLanguage.t('Pilih Kode Negara', 'Select Country Code'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textHeading,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: AppLanguage.t('Tutup', 'Close'),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextInput(
                key: const Key('cari-negara'),
                controller: _cari,
                hintText: AppLanguage.t('Cari negara atau kode', 'Search country or code'),
                prefixIcon: Icons.search_rounded,
                textInputAction: TextInputAction.search,
                onChanged: (q) => setState(() => _hasil = CountryDialCodes.cari(q)),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _hasil.isEmpty
                  ? Center(
                      child: Text(
                        AppLanguage.t('Negara tidak ditemukan', 'No country found'),
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.builder(
                      controller: scroll,
                      itemCount: _hasil.length,
                      itemBuilder: (context, i) {
                        final c = _hasil[i];
                        final aktif = c == widget.terpilih;
                        return ListTile(
                          key: Key('negara-${c.iso}'),
                          leading: CountryFlagIcon(c.iso, width: 28),
                          title: Text(
                            isId ? c.nameId : c.nameEn,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: aktif ? FontWeight.bold : FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                c.dialLabel,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              if (aktif) ...[
                                const SizedBox(width: 8),
                                const Icon(Icons.check_rounded, color: AppColors.primary, size: 20),
                              ],
                            ],
                          ),
                          selected: aktif,
                          onTap: () => Navigator.pop(context, c),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
