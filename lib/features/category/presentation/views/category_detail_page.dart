import 'package:flutter/material.dart';

import '../../../../core/components/state_views.dart';
import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../components/place_card.dart';
import '../viewmodels/category_view_model.dart';

class CategoryDetailPage extends StatefulWidget {
  final CategoryPlacesArgs args;

  const CategoryDetailPage({super.key, required this.args});

  @override
  State<CategoryDetailPage> createState() => _CategoryDetailPageState();
}

class _CategoryDetailPageState extends State<CategoryDetailPage> {
  late final CategoryViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = context.deps.createCategoryViewModel()
      ..ambilPlaceByKategoriData(widget.args.categoryId);
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.args.title)),
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) {
          if (_vm.isLoading) return const LoadingStateView();
          if (_vm.hasError) {
            return ErrorStateView(
              message: _vm.errorMessage ?? '',
              onRetry: _vm.retry,
            );
          }
          if (_vm.places.isEmpty) {
            return EmptyStateView(
              icon: Icons.travel_explore_rounded,
              title: AppLanguage.t(
                'Belum ada tempat di kategori ini',
                'No places in this category yet',
              ),
              message: AppLanguage.t(
                'Coba jelajahi kategori lainnya.',
                'Try exploring other categories.',
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _vm.retry,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.md,
              ),
              itemCount: _vm.places.length,
              itemBuilder: (context, index) {
                final item = _vm.places[index];
                return PlaceCard(
                  key: ValueKey(item.id),
                  item: item,
                  onDetailTap: () => Navigator.pushNamed(
                    context,
                    AppRoutes.placeDetail,
                    arguments: PlaceDetailArgs(
                      placeId: item.id,
                      categoryTitle: widget.args.title,
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
