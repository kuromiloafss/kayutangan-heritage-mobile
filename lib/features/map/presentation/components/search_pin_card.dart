import 'package:flutter/material.dart';

import '../../../../core/localization/app_language.dart';
import '../../domain/entities/pencarian.dart';

/// Kartu lokasi umum hasil pencarian (bukan tempat wisata resmi).
class SearchPinCard extends StatelessWidget {
  final LokasiEksternal lokasi;
  final bool routing;
  final VoidCallback onRoute;
  final VoidCallback onCancel;

  const SearchPinCard({
    super.key,
    required this.lokasi,
    required this.routing,
    required this.onRoute,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const ValueKey('kartu-lokasi-umum'),
      elevation: 6,
      borderRadius: BorderRadius.circular(18),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 10),
        child: Row(
          children: [
            const Icon(Icons.location_on_rounded, color: Color(0xFFD9480F), size: 30),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lokasi.nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                  if (lokasi.alamat != null)
                    Text(lokasi.alamat!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Color(0xFF757575))),
                  Text(
                    AppLanguage.t('Lokasi umum · bukan tempat wisata resmi', 'General location · not an official attraction'),
                    style: const TextStyle(fontSize: 10, color: Color(0xFF9E9E9E)),
                  ),
                ],
              ),
            ),
            if (!routing)
              IconButton.filledTonal(
                tooltip: AppLanguage.t('Rute ke lokasi ini', 'Route here'),
                icon: const Icon(Icons.directions_rounded),
                onPressed: onRoute,
              ),
            TextButton(
              key: const ValueKey('batal-lokasi-umum'),
              onPressed: onCancel,
              child: Text(AppLanguage.t('Batal', 'Cancel')),
            ),
          ],
        ),
      ),
    );
  }
}
