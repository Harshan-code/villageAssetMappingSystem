import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/enums.dart';

/// Compact rounded label used for statuses, categories and metadata.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    required this.color,
    this.tint,
    this.icon,
    this.dense = false,
    this.borderColor,
    this.trailing,
  });

  final String label;
  final Color color;
  final Color? tint;
  final IconData? icon;
  final bool dense;
  final Color? borderColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final background = tint ?? color.withValues(alpha: 0.08);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 7 : 9,
        vertical: dense ? 3 : 4.5,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: borderColor ?? color.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: dense ? 11 : 12.5, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: dense ? 10 : 11,
              height: 1.1,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
              color: color,
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 5),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class ConditionBadge extends StatelessWidget {
  const ConditionBadge(this.condition, {super.key, this.dense = false});

  final AssetCondition condition;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Pill(
      label: condition.label,
      color: condition.color,
      tint: condition.tint,
      dense: dense,
      icon: switch (condition) {
        AssetCondition.operational => Icons.check_circle_rounded,
        AssetCondition.needsRepair => Icons.build_circle_rounded,
        AssetCondition.criticalFailure => Icons.error_rounded,
      },
    );
  }
}

class GrievanceStatusBadge extends StatelessWidget {
  const GrievanceStatusBadge(this.status, {super.key, this.dense = false});

  final GrievanceStatus status;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Pill(
      label: status.label,
      color: status.color,
      tint: status.tint,
      dense: dense,
      icon: switch (status) {
        GrievanceStatus.pending => Icons.schedule_rounded,
        GrievanceStatus.inProgress => Icons.engineering_rounded,
        GrievanceStatus.resolved => Icons.verified_rounded,
      },
    );
  }
}

class CategoryBadge extends StatelessWidget {
  const CategoryBadge(this.category, {super.key, this.dense = false});

  final AssetCategory category;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Pill(
      label: category.label,
      color: category.color,
      tint: category.tint,
      dense: dense,
      icon: category.icon,
    );
  }
}

class UrgencyBadge extends StatelessWidget {
  const UrgencyBadge(this.score, {super.key, this.dense = false});

  final int score;
  final bool dense;

  Color get _color {
    if (score >= 8) return AppColors.rose;
    if (score >= 6) return AppColors.orange;
    if (score >= 4) return AppColors.amber;
    return AppColors.emerald;
  }

  String get _label {
    if (score >= 8) return 'Critical · $score/10';
    if (score >= 6) return 'High · $score/10';
    if (score >= 4) return 'Moderate · $score/10';
    return 'Low · $score/10';
  }

  @override
  Widget build(BuildContext context) {
    return Pill(
      label: dense ? '$score/10' : _label,
      color: _color,
      tint: _color.withValues(alpha: 0.09),
      dense: dense,
      icon: Icons.priority_high_rounded,
    );
  }
}

class StockBadge extends StatelessWidget {
  const StockBadge({
    super.key,
    required this.quantity,
    required this.threshold,
    this.dense = false,
  });

  final int quantity;
  final double threshold;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    if (quantity <= 0) {
      return Pill(
        label: dense ? 'Out' : 'Out of stock',
        color: AppColors.rose,
        tint: AppColors.roseSoft,
        dense: dense,
        icon: Icons.remove_shopping_cart_rounded,
      );
    }
    if (quantity <= threshold) {
      return Pill(
        label: dense ? 'Low' : 'Low stock',
        color: AppColors.amber,
        tint: AppColors.amberSoft,
        dense: dense,
        icon: Icons.warning_amber_rounded,
      );
    }
    return Pill(
      label: dense ? 'OK' : 'Healthy',
      color: AppColors.emerald,
      tint: AppColors.emeraldSoft,
      dense: dense,
      icon: Icons.check_circle_rounded,
    );
  }
}

/// Tiny coloured dot with optional text, used in legends and metadata rows.
class DotLabel extends StatelessWidget {
  const DotLabel({
    super.key,
    required this.color,
    required this.label,
    this.textColor,
    this.fontSize = 11.5,
    this.bold = false,
  });

  final Color color;
  final String label;
  final Color? textColor;
  final double fontSize;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: fontSize,
              color: textColor ?? AppColors.inkSecondary,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

/// Rounded square icon tile used at the head of KPI cards and list rows.
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    required this.color,
    this.tint,
    this.size = 38,
    this.iconSize,
    this.radius,
  });

  final IconData icon;
  final Color color;
  final Color? tint;
  final double size;
  final double? iconSize;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint ?? color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(radius ?? size * 0.28),
      ),
      child: Icon(icon, color: color, size: iconSize ?? size * 0.5),
    );
  }
}
