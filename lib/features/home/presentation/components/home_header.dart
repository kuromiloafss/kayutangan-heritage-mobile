import 'package:flutter/material.dart';

import '../../../../core/constants/assets.dart';
import '../../../../core/localization/app_language.dart';

class HomeHeader extends StatelessWidget {
  final VoidCallback onProfileTap;

  const HomeHeader({super.key, required this.onProfileTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Image.asset(
          AppAssets.logoDashboard,
          height: 38,
          fit: BoxFit.contain,
          semanticLabel: 'Kajoetangan Heritage',
        ),
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.grey.shade300, width: 1.5),
            color: Colors.white,
          ),
          child: IconButton(
            padding: EdgeInsets.zero,
            tooltip: AppLanguage.tr('account'),
            icon: const Icon(Icons.person, color: Color(0xFF424242), size: 24),
            onPressed: onProfileTap,
          ),
        ),
      ],
    );
  }
}
