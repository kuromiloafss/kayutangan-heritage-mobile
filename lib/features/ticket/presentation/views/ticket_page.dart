import 'package:flutter/material.dart';

import '../../../../core/components/app_button.dart';
import '../../../../core/components/app_feedback.dart';
import '../../../../core/components/app_network_image.dart';
import '../../../../core/components/pattern_background.dart';
import '../../../../core/components/text_input.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/purchase_info.dart';
import '../viewmodels/ticket_view_model.dart';

/// Tab Beli Tiket.
class TicketPage extends StatefulWidget {
  const TicketPage({super.key});

  @override
  State<TicketPage> createState() => _TicketPageState();
}

class _TicketPageState extends State<TicketPage> {
  static const _bannerImage =
      'https://images.unsplash.com/photo-1513694203232-719a280e022f?w=800&auto=format&fit=crop';

  late final TicketViewModel _vm = context.deps.ticketViewModel;
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _dateController = TextEditingController();
  final _timeController = TextEditingController();

  DateTime? _visitDate;
  TimeOfDay? _visitTime;
  late String _category;
  int? _estimatedTotal;

  @override
  void initState() {
    super.initState();
    final defaults = _vm.formDefaults;
    _nameController.text = defaults.visitorName;
    _category = defaults.category;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadInfo());
  }

  /// Harga & jam pembelian dari server (WIB). Tanggal default mengikuti server.
  Future<void> _loadInfo() async {
    final info = await _vm.muatInfoPembelian();
    if (!mounted || info == null) return;
    if (_visitDate == null || _visitDate!.isBefore(info.schedule.today)) {
      _setDate(info.schedule.defaultVisitDate);
    }
    _updateEstimate();
  }

  void _setDate(DateTime date) {
    setState(() {
      _visitDate = date;
      _dateController.text = Formatters.date(date);
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  Future<void> _updateEstimate() async {
    final total = await _vm.estimasiTotal(category: _category);
    if (mounted) setState(() => _estimatedTotal = total);
  }

  ThemeData _pickerTheme(BuildContext context) => Theme.of(context).copyWith(
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      onSurface: AppColors.textPrimary,
    ),
  );

  Future<void> _pickDate() async {
    final info = _vm.infoPembelian;
    if (info == null) {
      await _loadInfo();
      return;
    }
    // Rentang tanggal mengikuti tanggal server, bukan jam perangkat. Bila jam
    // kunjungan hari ini sudah berakhir, tanggal paling awal = besok.
    final first = info.schedule.todayVisitEnded
        ? info.schedule.today.add(const Duration(days: 1))
        : info.schedule.today;
    final last = first.add(Duration(days: info.maxDaysAhead));
    final initial = _visitDate == null || _visitDate!.isBefore(first) || _visitDate!.isAfter(last)
        ? info.schedule.defaultVisitDate
        : _visitDate!;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      builder: (context, child) =>
          Theme(data: _pickerTheme(context), child: child!),
    );
    if (picked == null) return;
    _setDate(picked);
  }

  /// Jam kunjungan untuk tanggal terpilih (dari jadwal server).
  VisitHours? get _visitHours {
    final info = _vm.infoPembelian;
    final date = _visitDate;
    if (info == null || date == null) return null;
    return info.schedule.visitSchedule.forDate(date);
  }

  Future<void> _pickTime() async {
    final hours = _visitHours;
    var initial = _visitTime ?? const TimeOfDay(hour: 9, minute: 0);
    if (hours != null && !hours.contains(initial.hour, initial.minute)) {
      initial = TimeOfDay(hour: hours.openMinutes ~/ 60, minute: hours.openMinutes % 60);
    }
    final picked = await showTimePicker(
      context: context,
      helpText: hours == null
          ? null
          : AppLanguage.t(
              'Jam kunjungan ${Formatters.time(hours.open)}–${Formatters.time(hours.close)} WIB',
              'Visiting hours ${Formatters.time(hours.open)}–${Formatters.time(hours.close)} WIB',
            ),
      initialTime: initial,
      builder: (context, child) =>
          Theme(data: _pickerTheme(context), child: child!),
    );
    if (picked == null) return;
    setState(() {
      _visitTime = picked;
      _timeController.text = Formatters.time(
        Formatters.timeOfDay(picked.hour, picked.minute),
      );
    });
  }

  String? _validateTime(String? _) {
    final time = _visitTime;
    if (time == null) {
      return AppLanguage.t(
        'Waktu kunjungan wajib diisi',
        'Visit time is required',
      );
    }
    // Harus di dalam jam kunjungan HARI pada tanggal kunjungan (dicek ulang server).
    final hours = _visitHours;
    if (hours != null && !hours.contains(time.hour, time.minute)) {
      return AppLanguage.t(
        'Pilih waktu antara ${Formatters.time(hours.open)}–${Formatters.time(hours.close)} WIB (jam kunjungan ${hours.day ?? ''}).',
        'Choose a time between ${Formatters.time(hours.open)}–${Formatters.time(hours.close)} WIB.',
      );
    }
    return null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final time = _visitTime!;
    final order = await _vm.buatPesanan(
      visitorName: _nameController.text,
      visitDate: _visitDate,
      visitTime: Formatters.timeOfDay(time.hour, time.minute),
      category: _category,
    );
    if (!mounted) return;
    if (order == null) {
      AppSnackbar.error(context, _vm.errorMessage ?? '');
      return;
    }
    Navigator.pushNamed(context, AppRoutes.orderSummary, arguments: order);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLanguage.t('Beli Tiket', 'Buy Ticket'))),
      body: PatternBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xl,
              vertical: AppSpacing.sm,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildBanner(),
                  const SizedBox(height: AppSpacing.md),
                  ListenableBuilder(
                    listenable: _vm,
                    builder: (context, _) => _PurchaseScheduleCard(
                      vm: _vm,
                      selectedDate: _visitDate,
                      onRetry: _loadInfo,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _buildFormCard(),
                  const SizedBox(height: AppSpacing.lg),
                  _buildTotalRow(),
                  const SizedBox(height: AppSpacing.lg),
                  ListenableBuilder(
                    listenable: _vm,
                    builder: (context, _) {
                      // Pembelian 24 jam: tombol aktif setelah info dari server dimuat.
                      final ready = _vm.infoPembelian != null;
                      return AppButton(
                        text: AppLanguage.t(
                          'Lanjutkan pembayaran',
                          'Continue to payment',
                        ),
                        trailingIcon: Icons.arrow_forward_rounded,
                        isLoading: _vm.isSubmittingOrder,
                        onPressed: ready ? _submit : null,
                      );
                    },
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBanner() {
    return SizedBox(
      height: 110,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AppNetworkImage(
            source: _bannerImage,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              gradient: LinearGradient(
                colors: [
                  Colors.black.withValues(alpha: 0.75),
                  Colors.black.withValues(alpha: 0.2),
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  AppLanguage.t('Akses Tiket Wisata', 'Tour Ticket Access'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Kampoeng Heritage Kayutangan',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow(),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLanguage.t('Data Pengunjung', 'Visitor Details'),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2E2E2E),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _RequiredLabel(AppLanguage.t('Nama Lengkap', 'Full Name')),
          TextInput(
            controller: _nameController,
            hintText: AppLanguage.t('Nama pengunjung', 'Visitor name'),
            prefixIcon: Icons.person_outline_rounded,
            textCapitalization: TextCapitalization.words,
            maxLength: 100,
            validator: Validators.name,
          ),
          const SizedBox(height: 14),
          _RequiredLabel(AppLanguage.t('Tanggal Kunjungan', 'Visit Date')),
          TextInput(
            controller: _dateController,
            hintText: AppLanguage.t('Pilih tanggal', 'Select date'),
            prefixIcon: Icons.calendar_today_outlined,
            readOnly: true,
            onTap: _pickDate,
            validator: (_) => _visitDate == null
                ? AppLanguage.t(
                    'Tanggal kunjungan wajib diisi',
                    'Visit date is required',
                  )
                : null,
          ),
          const SizedBox(height: 14),
          _RequiredLabel(AppLanguage.t('Waktu Kunjungan', 'Visit Time')),
          TextInput(
            controller: _timeController,
            hintText: AppLanguage.t('Pilih waktu', 'Select time'),
            prefixIcon: Icons.access_time_rounded,
            readOnly: true,
            onTap: _pickTime,
            validator: _validateTime,
          ),
          const SizedBox(height: 18),
          _RequiredLabel(
            AppLanguage.t('Kategori Pengunjung', 'Visitor Category'),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: _CategoryButton(
                  label: AppLanguage.t('Lokal', 'Local'),
                  icon: Icons.person_outline_rounded,
                  isSelected: _category == VisitorCategory.local,
                  onTap: () {
                    setState(() => _category = VisitorCategory.local);
                    _updateEstimate();
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _CategoryButton(
                  label: AppLanguage.t('Turis', 'Tourist'),
                  icon: Icons.language_rounded,
                  isSelected: _category == VisitorCategory.tourist,
                  onTap: () {
                    setState(() => _category = VisitorCategory.tourist);
                    _updateEstimate();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            key: const Key('info-satu-tiket'),
            children: [
              const Icon(Icons.info_outline_rounded, size: 16, color: AppColors.textMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  AppLanguage.t(
                    '1 akun hanya dapat membeli 1 tiket untuk setiap tanggal kunjungan.',
                    'Each account can buy 1 ticket per visit date.',
                  ),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTotalRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.primarySurfaceAlt,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              AppLanguage.t('Estimasi Total', 'Estimated Total'),
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF2C391E),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            _estimatedTotal == null
                ? '-'
                : Formatters.currency(_estimatedTotal!),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _RequiredLabel extends StatelessWidget {
  final String text;

  const _RequiredLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text.rich(
        TextSpan(
          text: text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF4A4A4A),
          ),
          children: const [
            TextSpan(
              text: ' *',
              style: TextStyle(color: AppColors.danger),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = isSelected ? Colors.white : const Color(0xFF333333);
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected ? AppColors.primary : Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? AppColors.primary : Colors.grey.shade300,
                width: 1.2,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: foreground, size: 20),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: foreground,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pembelian tiket 24 jam + jam kunjungan sesuai HARI pada tanggal yang
/// dipilih (jadwal dari server, WIB). Berubah otomatis saat tanggal diganti.
class _PurchaseScheduleCard extends StatelessWidget {
  final TicketViewModel vm;
  final DateTime? selectedDate;
  final VoidCallback onRetry;

  const _PurchaseScheduleCard({required this.vm, required this.selectedDate, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final info = vm.infoPembelian;
    if (info == null) {
      if (vm.isLoadingInfo) {
        return const LinearProgressIndicator(minHeight: 2);
      }
      return Container(
        key: const Key('purchase-info-error'),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4E5),
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
        child: Row(
          children: [
            const Icon(Icons.wifi_off_rounded, color: Color(0xFF9A6200)),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                vm.infoError ?? AppLanguage.t('Info pembelian belum dimuat.', 'Purchase info not loaded.'),
                style: const TextStyle(fontSize: 12, color: Color(0xFF6B4500)),
              ),
            ),
            TextButton(onPressed: onRetry, child: Text(AppLanguage.t('Coba lagi', 'Retry'))),
          ],
        ),
      );
    }
    final s = info.schedule;
    final date = selectedDate ?? s.defaultVisitDate;
    final hours = s.visitSchedule.forDate(date);
    final wd = s.visitSchedule.weekday;
    final we = s.visitSchedule.weekend;
    String rentang(VisitHours h) => '${Formatters.time(h.open)}–${Formatters.time(h.close)} WIB';
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('purchase-open'),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.primarySurfaceAlt,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.schedule_rounded, color: AppColors.primaryDark, size: 22),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLanguage.t('Jam kunjungan', 'Visiting hours'),
                    style: const TextStyle(fontSize: 11, color: AppColors.textBody),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${hours.day ?? ''}, ${Formatters.date(date)} · ${rentang(hours)}',
                    key: const Key('jam-kunjungan-terpilih'),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppLanguage.t(
                      'Senin–Jumat ${rentang(wd)} · Sabtu–Minggu ${rentang(we)}\nPembelian tiket tersedia 24 jam.',
                      'Mon–Fri ${rentang(wd)} · Sat–Sun ${rentang(we)}\nTickets can be purchased 24 hours a day.',
                    ),
                    style: const TextStyle(fontSize: 11, color: AppColors.textBody, height: 1.35),
                  ),
                  if (s.todayVisitEnded) ...[
                    const SizedBox(height: 4),
                    Text(
                      AppLanguage.t(
                        'Jam kunjungan hari ini sudah berakhir — pilih tanggal kunjungan mulai besok.',
                        "Today's visiting hours have ended — choose a visit date from tomorrow.",
                      ),
                      key: const Key('kunjungan-hari-ini-berakhir'),
                      style: const TextStyle(fontSize: 11, color: AppColors.warning, height: 1.35),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
