import 'package:flutter/material.dart';

import '../../../../core/components/state_views.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../account/presentation/views/account_page.dart';
import '../../../category/domain/entities/kategori.dart';
import '../../../map/presentation/views/map_locked_view.dart';
import '../../../map/presentation/views/tour_map_page.dart';
import '../../../ticket/presentation/views/ticket_page.dart';
import '../components/all_categories_dialog.dart';
import '../components/category_grid.dart';
import '../components/hero_banner.dart';
import '../components/home_header.dart';
import '../components/map_access_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  late final ValueNotifier<int> _homeTab = context.deps.homeTab;
  int _lastTab = HomeTab.home;

  /// Tab sebelum membuka Maps (tujuan tombol tutup Locked State).
  int _tabBeforeMap = HomeTab.home;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final deps = context.deps;
      deps.homeViewModel.ambilDataKategori(force: true);
      // Hak akses Maps (tiket valid hari ini) selalu dari backend.
      deps.mapAccessViewModel.refresh();
      // Kembali ke tab Beranda → muat ulang kategori (kategori baru dari admin).
      _homeTab.addListener(_onTabChanged);
      // Izin notifikasi diminta setelah pengguna berada di beranda,
      // bukan saat aplikasi baru dibuka.
      deps.notificationService.requestPermission();
      // Proses notifikasi yang ditekan sebelum beranda tampil.
      deps.markHomeReady();
    });
  }

  void _onTabChanged() {
    final tab = _homeTab.value;
    final deps = context.deps;
    if (tab == HomeTab.home && _lastTab != HomeTab.home) {
      deps.homeViewModel.ambilDataKategori(force: true);
      deps.mapAccessViewModel.refresh();
    }
    // Membuka Maps tanpa akses terverifikasi (mis. tiket baru dibayar,
    // notifikasi, "Buka Maps") -> cek ulang ke server dulu.
    if (tab == HomeTab.map && !deps.mapAccessViewModel.granted) {
      deps.mapAccessViewModel.refresh();
    }
    if (tab == HomeTab.map && _lastTab != HomeTab.map) _tabBeforeMap = _lastTab;
    _lastTab = tab;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final deps = context.deps;
    // Tiket bisa kedaluwarsa (ganti hari) atau baru dibayar saat aplikasi di latar.
    deps.mapAccessViewModel.refresh();
    if (_homeTab.value == HomeTab.home) {
      deps.homeViewModel.ambilDataKategori(force: true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _homeTab.removeListener(_onTabChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deps = context.deps;
    final homeTab = deps.homeTab;
    final mapAccess = deps.mapAccessViewModel;
    return ListenableBuilder(
      listenable: Listenable.merge([homeTab, mapAccess]),
      builder: (context, _) {
        final currentIndex = homeTab.value;
        // Maps selalu tampil sebagai menu utama; tanpa tiket valid -> Locked State.
        return PopScope(
          // Tombol back di tab selain Beranda kembali ke Beranda dulu.
          canPop: currentIndex == HomeTab.home,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) homeTab.value = HomeTab.home;
          },
          child: Scaffold(
            // Lazy rendering: hanya tab aktif yang dibangun (peta cukup berat).
            body: switch (currentIndex) {
              HomeTab.ticket => const TicketPage(),
              // Route Maps dijaga: tanpa akses terverifikasi server -> Locked State
              // (marker, detail, pencarian & rute tidak dimuat sama sekali).
              HomeTab.map => mapAccess.granted
                  ? const TourMapPage()
                  : MapLockedView(
                      vm: mapAccess,
                      onBuyTicket: () => homeTab.value = HomeTab.ticket,
                      onClose: () => homeTab.value = _tabBeforeMap == HomeTab.map ? HomeTab.home : _tabBeforeMap,
                    ),
              HomeTab.account => const AccountPage(),
              _ => const _HomeContent(),
            },
            bottomNavigationBar: BottomNavigationBar(
              key: const Key('nav-utama'),
              type: BottomNavigationBarType.fixed,
              currentIndex: currentIndex,
              onTap: (index) => homeTab.value = index,
              items: [
                BottomNavigationBarItem(
                  icon: const Icon(Icons.home_outlined),
                  activeIcon: const Icon(Icons.home),
                  label: AppLanguage.tr('home'),
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.confirmation_num_outlined),
                  activeIcon: const Icon(Icons.confirmation_num),
                  label: AppLanguage.tr('ticket'),
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.location_on_outlined, key: Key('nav-peta')),
                  activeIcon: const Icon(Icons.location_on),
                  label: AppLanguage.tr('tour_map'),
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.person_outline),
                  activeIcon: const Icon(Icons.person),
                  label: AppLanguage.tr('account'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent();

  void _openCategory(BuildContext context, Kategori category) {
    Navigator.pushNamed(
      context,
      AppRoutes.categoryPlaces,
      arguments: CategoryPlacesArgs(
        categoryId: category.id,
        title: AppLanguage.tr(category.id) == category.id
            ? category.title
            : AppLanguage.tr(category.id),
      ),
    );
  }

  void _openAllCategories(BuildContext context, List<Kategori> categories) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (_) => AllCategoriesDialog(
        categories: categories,
        onCategoryTap: (category) => _openCategory(context, category),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final deps = context.deps;
    final vm = deps.homeViewModel;
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () => vm.ambilDataKategori(force: true),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HomeHeader(
                onProfileTap: () => deps.homeTab.value = HomeTab.account,
              ),
              const SizedBox(height: 18),
              const HeroBanner(),
              const SizedBox(height: AppSpacing.lg),
              ListenableBuilder(
                listenable: deps.mapAccessViewModel,
                builder: (context, _) {
                  final granted = deps.mapAccessViewModel.granted;
                  return MapAccessCard(
                    granted: granted,
                    onTap: () => deps.homeTab.value = granted ? HomeTab.map : HomeTab.ticket,
                  );
                },
              ),
              const SizedBox(height: 22),
              ListenableBuilder(
                listenable: vm,
                builder: (context, _) {
                  if (vm.isLoading && vm.kategori.isEmpty) {
                    return const SizedBox(
                      height: 180,
                      child: LoadingStateView(),
                    );
                  }
                  if (vm.hasError && vm.kategori.isEmpty) {
                    return ErrorStateView(
                      message: vm.errorMessage ?? '',
                      onRetry: () => vm.ambilDataKategori(force: true),
                    );
                  }
                  return CategoryGrid(
                    categories: vm.kategori,
                    onCategoryTap: (category) =>
                        _openCategory(context, category),
                    onSeeAllTap: () =>
                        _openAllCategories(context, vm.semuaKategori),
                  );
                },
              ),
              const SizedBox(height: 36),
              const Center(
                child: Text(
                  'Develop by: Calon Orang Orang Sukses',
                  style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}
