import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../localization/app_language.dart';

/// Aksi standar untuk sebuah tempat.
enum PlaceAction { detail, showOnMap, directions }

/// Satu standar tombol aksi tempat (Lihat Detail / Tampilkan di Maps /
/// Petunjuk Arah): tinggi, radius, ukuran & tebal teks, padding, dan ikon
/// selalu sama. Penekanan berbeda tetap dalam satu sistem:
/// - Petunjuk Arah : utama (hijau tua terisi)
/// - Tampilkan Maps: sekunder (hijau muda / tonal)
/// - Lihat Detail  : tersier (garis hijau)
class PlaceActionButton extends StatelessWidget {
  final PlaceAction action;
  final VoidCallback? onPressed;

  static const double height = 44;
  static const double radius = 12;
  static const _primary = Color(0xFF3F5A2A); // putih di atasnya: kontras > 7:1
  static const _tonalBg = Color(0xFFE4EDDA);
  static const _tonalFg = Color(0xFF2E3D22);

  const PlaceActionButton({super.key, required this.action, required this.onPressed});

  static String label(PlaceAction action) => switch (action) {
    PlaceAction.detail => AppLanguage.t('Lihat Detail', 'View Details'),
    PlaceAction.showOnMap => AppLanguage.t('Tampilkan di Maps', 'Show on Map'),
    PlaceAction.directions => AppLanguage.t('Petunjuk Arah', 'Directions'),
  };

  static IconData icon(PlaceAction action) => switch (action) {
    PlaceAction.detail => Icons.info_outline_rounded,
    PlaceAction.showOnMap => Icons.map_outlined,
    PlaceAction.directions => Icons.directions_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final (background, foreground, border) = switch (action) {
      PlaceAction.directions => (_primary, Colors.white, _primary),
      PlaceAction.showOnMap => (_tonalBg, _tonalFg, _tonalBg),
      PlaceAction.detail => (Colors.white, _tonalFg, AppColors.primaryMuted),
    };
    final enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: SizedBox(
        height: height,
        child: Material(
          color: background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
            side: BorderSide(color: border, width: 1.2),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon(action), size: 18, color: foreground),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label(action),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, height: 1.2, color: foreground),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Deretan tombol aksi tempat dengan lebar sama. Layar sempit -> bertumpuk
/// (tinggi & bentuk tetap sama) agar teks tidak terpotong / tombol bertumpuk.
class PlaceActionBar extends StatelessWidget {
  /// Urutan tampil: [PlaceAction.detail], [PlaceAction.showOnMap], [PlaceAction.directions].
  final Map<PlaceAction, VoidCallback?> actions;

  static const double spacing = 8;
  static const double _minButtonWidth = 118;

  const PlaceActionBar({super.key, required this.actions});

  @override
  Widget build(BuildContext context) {
    final items = [
      for (final action in PlaceAction.values)
        if (actions.containsKey(action))
          PlaceActionButton(key: Key('aksi-${action.name}'), action: action, onPressed: actions[action]),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final minWidth = _minButtonWidth * MediaQuery.textScalerOf(context).scale(1);
        bool fits(int n) => (constraints.maxWidth - spacing * (n - 1)) / n >= minWidth;
        Widget row(List<Widget> buttons) => Row(
          children: [
            for (var i = 0; i < buttons.length; i++) ...[
              if (i > 0) const SizedBox(width: spacing),
              Expanded(child: buttons[i]),
            ],
          ],
        );
        if (fits(items.length)) return row(items);
        // 3 tombol: dua sebaris + aksi utama (terakhir) selebar penuh.
        if (items.length == 3 && fits(2)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [row(items.sublist(0, 2)), const SizedBox(height: spacing), items[2]],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(height: spacing),
              items[i],
            ],
          ],
        );
      },
    );
  }
}
