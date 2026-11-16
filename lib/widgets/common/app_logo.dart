import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Brand lock-up used on the login screen, navigation bars and citizen hero.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 40,
    this.showText = true,
    this.subtitle,
    this.light = false,
    this.textSize,
  });

  final double size;
  final bool showText;
  final String? subtitle;
  final bool light;
  final double? textSize;

  @override
  Widget build(BuildContext context) {
    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppColors.indigoGradient,
        borderRadius: BorderRadius.circular(size * 0.29),
        boxShadow: [
          BoxShadow(
            color: AppColors.indigo.withValues(alpha: 0.28),
            blurRadius: size * 0.45,
            offset: Offset(0, size * 0.16),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.holiday_village_rounded,
            color: Colors.white,
            size: size * 0.52,
          ),
          Positioned(
            right: size * 0.18,
            top: size * 0.18,
            child: Container(
              width: size * 0.16,
              height: size * 0.16,
              decoration: const BoxDecoration(
                color: AppColors.emeraldBright,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );

    if (!showText) return mark;

    final titleColor = light ? Colors.white : AppColors.ink;
    final subColor = light ? Colors.white70 : AppColors.inkMuted;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: size * 0.32),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Village Asset Map',
              style: TextStyle(
                fontSize: textSize ?? size * 0.43,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.7,
                color: titleColor,
                height: 1.05,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: TextStyle(
                  fontSize: size * 0.24,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.9,
                  color: subColor,
                  height: 1.1,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Small decorative emblem used inside cards and the citizen hero.
class BrandEmblem extends StatelessWidget {
  const BrandEmblem({super.key, this.size = 56, this.icon = Icons.landscape_rounded});

  final double size;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.indigoSoft,
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: AppColors.border),
      ),
      child: Icon(icon, color: AppColors.indigo, size: size * 0.46),
    );
  }
}
