import 'package:flutter/material.dart';

import '../../../../core/localization/app_language.dart';
import '../../../category/domain/entities/kategori.dart';
import 'category_tile.dart';

class AllCategoriesDialog extends StatelessWidget {
  final List<Kategori> categories;
  final ValueChanged<Kategori> onCategoryTap;

  const AllCategoriesDialog({
    super.key,
    required this.categories,
    required this.onCategoryTap,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppLanguage.t('Semua Kategori', 'All Categories'),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E1E1E),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppLanguage.t(
                            'Jelajahi semua kategori yang tersedia di Kajoetangan Heritage',
                            'Explore every category available in Kajoetangan Heritage',
                          ),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF757575),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: AppLanguage.tr('close'),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close,
                      color: Color(0xFF555555),
                      size: 22,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Flexible(
                child: GridView.builder(
                  shrinkWrap: true,
                  itemCount: categories.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.9,
                  ),
                  itemBuilder: (context, index) {
                    final item = categories[index];
                    return CategoryTile(
                      category: item,
                      emojiSize: 38,
                      fontSize: 12,
                      radius: 20,
                      onTap: () {
                        Navigator.pop(context);
                        onCategoryTap(item);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
