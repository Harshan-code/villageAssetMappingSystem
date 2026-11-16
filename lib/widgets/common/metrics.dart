import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'app_card.dart';
import 'badges.dart';

/// Executive KPI card with icon, value, label and optional caption/trend.
class KpiCard extends StatelessWidget {
  const KpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    this.caption,
    this.trend,
    this.trendPositive = true,
    this.onTap,
    this.dense = false,
    this.tint,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;
  final String? caption;
  final String? trend;
  final bool trendPositive;
  final VoidCallback? onTap;
  final bool dense;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      hoverLift: onTap != null,
      padding: EdgeInsets.all(dense ? 15 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(
                icon: icon,
                color: accent,
                tint: tint,
                size: dense ? 32 : 38,
                iconSize: dense ? 16 : 19,
              ),
              const Spacer(),
              if (trend != null)
                Pill(
                  label: trend!,
                  color: trendPositive ? AppColors.emerald : AppColors.rose,
                  tint: trendPositive ? AppColors.emeraldSoft : AppColors.roseSoft,
                  dense: true,
                  icon: trendPositive
                      ? Icons.trending_up_rounded
                      : Icons.trending_down_rounded,
                ),
            ],
          ),
          SizedBox(height: dense ? 12 : 16),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontSize: dense ? 21 : 26,
                height: 1.05,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.9,
                color: AppColors.ink,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.inkSecondary,
            ),
          ),
          if (caption != null) ...[
            const SizedBox(height: 3),
            Text(
              caption!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10.5, color: AppColors.inkMuted),
            ),
          ],
        ],
      ),
    );
  }
}

/// Small label/value block used inside cards.
class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.color = AppColors.indigo,
    this.tint,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Color color;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tint ?? AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: color),
            const SizedBox(height: 7),
          ],
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 17,
              height: 1.1,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: AppColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Rounded avatar used in the navbar and grievance rows.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.initials,
    this.size = 36,
    this.color = AppColors.indigo,
    this.tint = AppColors.indigoSoft,
    this.icon,
  });

  final String initials;
  final double size;
  final Color color;
  final Color tint;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tint,
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: icon != null
          ? Icon(icon, size: size * 0.46, color: color)
          : Text(
              initials,
              style: TextStyle(
                fontSize: size * 0.34,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
                color: color,
              ),
            ),
    );
  }
}
