import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/enums.dart';

class MapToolbar extends StatelessWidget {
  const MapToolbar({
    super.key,
    required this.activeTool,
    required this.onToolSelected,
    this.maxHeight,
  });

  final MapTool? activeTool;
  final ValueChanged<MapTool> onToolSelected;

  /// Keeps the rail reachable on short mobile viewports.
  final double? maxHeight;

  @override
  Widget build(BuildContext context) {
    final rail = Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.floatingShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var index = 0; index < MapTool.values.length; index++) ...[
            if (index == 3 || index == 5)
              Container(
                width: 24,
                height: 1,
                margin: const EdgeInsets.symmetric(vertical: 4),
                color: AppColors.border,
              ),
            _ToolButton(
              tool: MapTool.values[index],
              active: activeTool == MapTool.values[index],
              onTap: () => onToolSelected(MapTool.values[index]),
            ),
          ],
        ],
      ),
    );

    if (maxHeight == null) return rail;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight!),
      child: SingleChildScrollView(child: rail),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.tool,
    required this.active,
    required this.onTap,
  });

  final MapTool tool;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tool.label,
      waitDuration: const Duration(milliseconds: 250),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 1.5),
        child: Material(
          color: active ? AppColors.indigo : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(9),
            child: Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                boxShadow: active ? AppColors.fabShadow : null,
              ),
              child: Icon(
                tool.icon,
                size: 18,
                color: active ? Colors.white : AppColors.inkSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
