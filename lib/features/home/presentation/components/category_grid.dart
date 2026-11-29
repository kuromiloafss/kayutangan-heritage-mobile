import 'package:flutter/material.dart';

import '../../../../core/components/state_views.dart';
import '../../../../core/localization/app_language.dart';
import '../../../category/domain/entities/kategori.dart';
import 'category_tile.dart';

class CategoryGrid extends StatelessWidget {
  final List<Kategori> categories;
  final ValueChanged<Kategori> onCategoryTap;
  final VoidCallback onSeeAllTap;

  const CategoryGrid({
    super.key,
    required this.categories,
    required this.onCategoryTap,
    required this.onSeeAllTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              AppLanguage.t('Kategori Jelajah', 'Explore Categories'),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E1E1E),
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF757575),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: const Size(48, 36),
              ),
              onPressed: onSeeAllTap,
              child: Text(
                AppLanguage.tr('see_all'),
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (categories.isEmpty)
          EmptyStateView(
            icon: Icons.category_outlined,
            title: AppLanguage.t(
              'Kategori belum tersedia',
              'No categories yet',
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              // 4 kolom di ponsel, menyesuaikan pada layar lebar / tablet.
              final columns = (constraints.maxWidth / 90).floor().clamp(4, 8);
              return GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                itemCount: categories.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.85,
                ),
                itemBuilder: (context, index) => CategoryTile(
                  category: categories[index],
                  onTap: () => onCategoryTap(categories[index]),
                ),
              );
            },
          ),
      ],
    );
  }
}
