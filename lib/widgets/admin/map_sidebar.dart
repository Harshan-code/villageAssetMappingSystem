import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/enums.dart';
import '../../providers/app_state_provider.dart';
import '../common/badges.dart';
import '../common/controls.dart';


class MapSidebar extends StatelessWidget {
  const MapSidebar({super.key, this.onBeforeAction});

  /// Called before launching a map tool (used to close the mobile sheet).
  final VoidCallback? onBeforeAction;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final selected = state.selectedAsset;
    final recentLogs = state.auditLogs.take(4).toList();

    return SidebarPanel(
      width: 300,
      footer: Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: () {
                onBeforeAction?.call();
                state.openTool(MapTool.addAsset);
              },
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              icon: const Icon(Icons.add_location_alt_rounded, size: 16),
              label: const Text('Add asset', style: TextStyle(fontSize: 12)),
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Fit all assets',
            child: OutlinedButton(
              onPressed: state.requestMapFit,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(40, 40),
                padding: EdgeInsets.zero,
              ),
              child: const Icon(Icons.fit_screen_rounded, size: 17),
            ),
          ),
        ],
      ),
      children: [
        SidebarSection(
          title: 'Base imagery',
          subtitle: 'Tap a layer to switch instantly',
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: MapBaseLayer.values.map((layer) {
              final active = state.baseLayer == layer;
              return Material(
                color: active ? AppColors.indigo : AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => state.setBaseLayer(layer),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: active ? AppColors.indigo : AppColors.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          layer.icon,
                          size: 12,
                          color: active ? Colors.white : AppColors.inkMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          layer.label.split(' ').first,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: active ? Colors.white : AppColors.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        SidebarSection(
          title: 'Category coverage',
          subtitle: '${state.visibleAssets.length} assets in current view',
          trailing: state.activeAssetFilterCount > 0
              ? TextButton(
                  onPressed: state.clearAssetFilters,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Clear', style: TextStyle(fontSize: 10)),
                )
              : null,
          child: Column(
            children: AssetCategory.values.map((category) {
              final count =
                  state.assets.where((asset) => asset.category == category).length;
              return SelectableRow(
                label: category.label,
                selected: state.categoryFilter.contains(category),
                icon: category.icon,
                color: category.color,
                tint: category.tint,
                count: count,
                onTap: () => state.toggleCategory(category),
                dense: true,
              );
            }).toList(),
          ),
        ),
        SidebarSection(
          title: 'Selected asset',
          subtitle: selected == null
              ? 'Tap any map marker to inspect it'
              : 'Inspection panel',
          child: selected == null
              ? Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.touch_app_rounded, size: 17, color: AppColors.inkMuted),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Select an asset to see condition, population served and linked complaints.',
                          style: TextStyle(
                            fontSize: 10,
                            height: 1.45,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconTile(
                          icon: selected.category.icon,
                          color: selected.category.color,
                          tint: selected.category.tint,
                          size: 34,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                selected.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 3),
                              ConditionBadge(selected.condition, dense: true),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    InfoRow(label: 'Ward', value: 'Ward ${selected.wardNumber}'),
                    InfoRow(
                      label: 'Population served',
                      value: Formatters.number(selected.populationServed),
                    ),
                    InfoRow(
                      label: 'Coordinates',
                      value: Formatters.coordinates(selected.latitude, selected.longitude),
                    ),
                    InfoRow(
                      label: 'Linked tickets',
                      value: '${state.grievancesForAsset(selected.id).length}',
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              onBeforeAction?.call();
                              state.openTool(MapTool.editAsset);
                            },
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 34),
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            child: const Text('Edit record', style: TextStyle(fontSize: 10.5)),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => state.focusAsset(selected),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 34),
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            child: const Text('Locate', style: TextStyle(fontSize: 10.5)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
        SidebarSection(
          title: 'Recent activity',
          subtitle: 'Latest registry actions',
          child: recentLogs.isEmpty
              ? const Text(
                  'No activity recorded yet.',
                  style: TextStyle(fontSize: 10.5, color: AppColors.inkMuted),
                )
              : Column(
                  children: recentLogs.map((log) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 9),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            margin: const EdgeInsets.only(top: 4),
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppColors.emeraldBright,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  log.actionType,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    height: 1.4,
                                    color: AppColors.inkSecondary,
                                  ),
                                ),
                                Text(
                                  Formatters.relative(log.timestamp),
                                  style: const TextStyle(
                                    fontSize: 8.5,
                                    color: AppColors.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }
}
