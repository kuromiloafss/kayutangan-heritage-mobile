import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../theme/app_theme.dart';

enum AppButtonVariant { primary, outline, danger }

/// Tombol utama aplikasi dengan dukungan state loading & ikon.
class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final AppButtonVariant variant;
  final IconData? icon;
  final IconData? trailingIcon;
  final double height;

  const AppButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.trailingIcon,
    this.height = AppSpacing.buttonHeight,
  });

  @override
  Widget build(BuildContext context) {
    final isOutline = variant != AppButtonVariant.primary;
    final foreground = switch (variant) {
      AppButtonVariant.primary => Colors.white,
      AppButtonVariant.outline => AppColors.primary,
      AppButtonVariant.danger => AppColors.danger,
    };
    final effectiveOnPressed = isLoading ? null : onPressed;

    final child = isLoading
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: isOutline ? foreground : Colors.white,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: foreground),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: Text(
                  text,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: foreground,
                  ),
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Icon(trailingIcon, size: 20, color: foreground),
              ],
            ],
          );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
    );

    return SizedBox(
      width: double.infinity,
      height: height,
      child: isOutline
          ? OutlinedButton(
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                minimumSize: Size.fromHeight(height),
                side: BorderSide(
                  color: variant == AppButtonVariant.danger
                      ? AppColors.dangerLight
                      : AppColors.primary,
                  width: 1.3,
                ),
                shape: shape,
              ),
              onPressed: effectiveOnPressed,
              child: child,
            )
          : ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: Size.fromHeight(height),
                shape: shape,
              ),
              onPressed: effectiveOnPressed,
              child: child,
            ),
    );
  }
}
