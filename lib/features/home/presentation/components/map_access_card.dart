import 'package:flutter/material.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/localization/app_language.dart';

/// Kartu beranda: tanpa tiket valid -> ajakan membeli tiket; dengan tiket
/// valid hari ini (diverifikasi server) -> pintasan membuka Maps.
class MapAccessCard extends StatelessWidget {
  final VoidCallback onTap;
  final bool granted;

  const MapAccessCard({super.key, required this.onTap, this.granted = false});

  @override
  Widget build(BuildContext context) {
    return Material(
      key: Key(granted ? 'kartu-buka-peta' : 'kartu-beli-tiket-peta'),
      color: const Color(0xFF354428),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  granted ? Icons.map_outlined : Icons.confirmation_num_outlined,
                  color: const Color(0xFF354428),
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      granted
                          ? AppLanguage.t('Buka Peta Wisata', 'Open Tour Map')
                          : AppLanguage.t('Buka Akses Peta', 'Unlock Map Access'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      granted
                          ? AppLanguage.t(
                              'Tiketmu berlaku hari ini — jelajahi peta & petunjuk arah',
                              'Your ticket is valid today — explore the map & directions',
                            )
                          : AppLanguage.t(
                              'Beli tiket dulu untuk mengakses peta real-time',
                              'Buy a ticket to access the real-time map',
                            ),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_rounded,
                color: AppColors.primary,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
