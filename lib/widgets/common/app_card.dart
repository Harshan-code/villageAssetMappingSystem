import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Standard white surface with the executive light border and soft shadow.
class AppCard extends StatefulWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.margin,
    this.onTap,
    this.radius = 16,
    this.color = AppColors.surface,
    this.borderColor = AppColors.border,
    this.showShadow = true,
    this.hoverLift = false,
    this.hoverColor,
    this.clipBehavior = Clip.none,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final double radius;
  final Color color;
  final Color borderColor;
  final bool showShadow;
  final bool hoverLift;
  final Color? hoverColor;
  final Clip clipBehavior;

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final interactive = widget.onTap != null;
    final lifted = interactive && widget.hoverLift && _hovered;

    return MouseRegion(
      cursor: interactive ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) {
        if (interactive || widget.hoverLift) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (_hovered) setState(() => _hovered = false);
      },
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          curve: Curves.easeOut,
          margin: widget.margin,
          clipBehavior: widget.clipBehavior,
          decoration: BoxDecoration(
            color: lifted && widget.hoverColor != null
                ? widget.hoverColor
                : widget.color,
            borderRadius: BorderRadius.circular(widget.radius),
            border: Border.all(
              color: lifted ? AppColors.borderStrong : widget.borderColor,
            ),
            boxShadow: !widget.showShadow
                ? const []
                : lifted
                    ? AppColors.floatingShadow
                    : AppColors.cardShadow,
          ),
          child: Padding(
            padding: widget.padding,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
