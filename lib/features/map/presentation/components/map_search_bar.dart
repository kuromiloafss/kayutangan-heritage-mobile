import 'package:flutter/material.dart';

import '../../../../core/components/app_emoji.dart';
import '../../../category/domain/kategori_icon.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/localization/app_language.dart';
import '../viewmodels/map_view_model.dart';

/// Kolom pencarian + chip filter kategori di atas peta.
class MapSearchBar extends StatefulWidget {
  final MapViewModel vm;

  const MapSearchBar({super.key, required this.vm});

  @override
  State<MapSearchBar> createState() => _MapSearchBarState();
}

class _MapSearchBarState extends State<MapSearchBar> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.vm.searchQuery,
  );

  @override
  void initState() {
    super.initState();
    widget.vm.addListener(_syncQuery);
  }

  @override
  void dispose() {
    widget.vm.removeListener(_syncQuery);
    _controller.dispose();
    super.dispose();
  }

  /// Menyamakan teks bila query direset dari luar (misal fokus tempat).
  void _syncQuery() {
    if (_controller.text != widget.vm.searchQuery) {
      _controller.text = widget.vm.searchQuery;
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppColors.shadow(0.08),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextField(
            controller: _controller,
            onChanged: vm.setSearchQuery,
            onSubmitted: (_) => vm.retrySearch(),
            textInputAction: TextInputAction.search,
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              filled: false,
              hintText: AppLanguage.tr('search_place_hint'),
              hintStyle: const TextStyle(
                fontSize: 12,
                color: Color(0xFF888888),
              ),
              prefixIcon: const Icon(
                Icons.search,
                size: 20,
                color: Color(0xFF757575),
              ),
              // Batal pencarian: kosongkan kata kunci, tutup hasil & keyboard.
              suffixIcon: vm.searchQuery.isEmpty
                  ? null
                  : TextButton(
                      key: const ValueKey('batal-pencarian'),
                      onPressed: () {
                        _controller.clear();
                        FocusScope.of(context).unfocus();
                        vm.cancelSearch();
                      },
                      child: Text(AppLanguage.t('Batal', 'Cancel'), style: const TextStyle(fontSize: 12)),
                    ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: vm.categoryKeys.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final key = vm.categoryKeys[index];
              final selected = vm.selectedCategoryKey == key;
              final isAll = key == MapViewModel.allCategoryKey;
              // Warna kategori = warna marker di peta (legenda konsisten).
              final color = isAll ? AppColors.primary : vm.categoryColor(key);
              // Label & emoji dari kategori backend (kunci = ID kategori).
              final emoji = vm.categoryEmoji(key);
              return FilterChip(
                key: Key('filter-kategori-$key'),
                avatar: isAll
                    ? null
                    : Container(
                        key: Key('warna-kategori-$key'),
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        // Lingkaran warna = warna marker; emoji kategori di atasnya.
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: AppEmoji(KategoriIcon.resolve(emoji, namaKategori: vm.categoryLabel(key)), size: 18),
                      ),
                label: Text(isAll ? AppLanguage.tr(key) : vm.categoryLabel(key)),
                labelStyle: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: selected ? Colors.white : const Color(0xFF444444),
                ),
                selected: selected,
                showCheckmark: false,
                selectedColor: color,
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: selected ? color : color.withValues(alpha: 0.45)),
                ),
                onSelected: (_) => vm.selectCategory(key),
              );
            },
          ),
        ),
      ],
    );
  }
}
