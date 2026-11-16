import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/csv_exports.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/web_download.dart';
import '../../models/enums.dart';
import '../../providers/app_state_provider.dart';
import '../common/badges.dart';
import '../common/controls.dart';
import '../common/dialogs.dart';
import '../common/metrics.dart';
import '../common/tab_layout.dart';

class AnalysisSidebar extends StatelessWidget {
  const AnalysisSidebar({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final estimate = state.repairEstimate;

    return SidebarPanel(
      width: 306,
      footer: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                downloadTextFile(
                  fileName: 'village_asset_map_repair_estimate.csv',
                  content: CsvExports.repairEstimate(estimate),
                );
                showToast(context, 'Repair estimate exported as CSV.');
              },
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 38),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              icon: const Icon(Icons.download_rounded, size: 15),
              label: const Text('Export estimate', style: TextStyle(fontSize: 11)),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: state.resetAnalysisFilters,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              icon: const Icon(Icons.restart_alt_rounded, size: 15),
              label: const Text('Reset analysis scope', style: TextStyle(fontSize: 11)),
            ),
          ),
        ],
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: AppColors.indigoGradient,
            borderRadius: BorderRadius.circular(14),
            boxShadow: AppColors.fabShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.insights_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'INTELLIGENCE HUB',
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                            color: Colors.white70,
                          ),
                        ),
                        Text(
                          'Executive analysis',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      '${state.analysisAssets.length} ASSETS',
                      style: const TextStyle(
                        fontSize: 7.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Repair liability ${Formatters.compactInr(estimate.total)} across '
                '${estimate.damagedAssets} damaged assets.',
                style: const TextStyle(
                  fontSize: 10,
                  height: 1.5,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: MetricTile(
                label: 'Critical',
                value: '${state.criticalCount}',
                icon: Icons.error_rounded,
                color: AppColors.rose,
                tint: AppColors.roseSoft,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: MetricTile(
                label: 'Needs repair',
                value: '${state.needsRepairCount}',
                icon: Icons.build_circle_rounded,
                color: AppColors.amber,
                tint: AppColors.amberSoft,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: MetricTile(
                label: 'Wards',
                value: '${state.wardNumbers.length}',
                icon: Icons.grid_view_rounded,
                color: AppColors.indigo,
                tint: AppColors.indigoMist,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: MetricTile(
                label: 'Open tickets',
                value: '${state.openGrievanceCount}',
                icon: Icons.notifications_active_rounded,
                color: AppColors.emerald,
                tint: AppColors.emeraldSoft,
              ),
            ),
          ],
        ),
        SidebarSection(
          title: 'Ward filter',
          subtitle: 'Focus the estimate on selected wards',
          trailing: state.wardFilter.isNotEmpty
              ? _ClearMini(onTap: () {
                  for (final ward in state.wardFilter.toList()) {
                    state.toggleWard(ward);
                  }
                })
              : null,
          child: Column(
            children: state.wardNumbers.map((ward) {
              final wardAssets =
                  state.assets.where((asset) => asset.wardNumber == ward).toList();
              final critical = wardAssets
                  .where((asset) => asset.condition == AssetCondition.criticalFailure)
                  .length;
              return SelectableRow(
                label: 'Ward $ward',
                meta: '${wardAssets.length} assets · $critical critical',
                selected: state.wardFilter.contains(ward),
                onTap: () => state.toggleWard(ward),
                count: wardAssets.length,
                dense: true,
                icon: Icons.location_city_rounded,
                color: critical > 0 ? AppColors.rose : AppColors.indigo,
                tint: critical > 0 ? AppColors.roseSoft : AppColors.indigoSoft,
              );
            }).toList(),
          ),
        ),
        SidebarSection(
          title: 'Category scope',
          subtitle: 'Restrict analysis to infrastructure types',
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
          title: 'Budget calculation model',
          subtitle: 'Overheads applied to material subtotal',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ToggleField(
                title: 'Labour & deployment',
                subtitle: '${state.labourPct.round()}% of materials',
                value: state.labourEnabled,
                onChanged: (_) => state.toggleLabour(),
                icon: Icons.engineering_rounded,
              ),
              if (state.labourEnabled)
                LabeledSlider(
                  label: 'Labour rate',
                  value: state.labourPct,
                  min: 5,
                  max: 40,
                  divisions: 35,
                  suffix: '%',
                  onChanged: state.setLabourPct,
                ),
              ToggleField(
                title: 'Contingency reserve',
                subtitle: '${state.contingencyPct.round()}% of materials',
                value: state.contingencyEnabled,
                onChanged: (_) => state.toggleContingency(),
                icon: Icons.savings_rounded,
              ),
              if (state.contingencyEnabled)
                LabeledSlider(
                  label: 'Contingency rate',
                  value: state.contingencyPct,
                  min: 2,
                  max: 20,
                  divisions: 18,
                  suffix: '%',
                  onChanged: state.setContingencyPct,
                ),
              ToggleField(
                title: 'GST',
                subtitle: '${state.gstPct.round()}% on taxable value',
                value: state.gstEnabled,
                onChanged: (_) => state.toggleGst(),
                icon: Icons.receipt_long_rounded,
              ),
              if (state.gstEnabled)
                LabeledSlider(
                  label: 'GST rate',
                  value: state.gstPct,
                  min: 5,
                  max: 28,
                  divisions: 23,
                  suffix: '%',
                  onChanged: state.setGstPct,
                ),
              ToggleField(
                title: 'Emergency mobilisation',
                subtitle: '${state.emergencyPct.round()}% rapid-response reserve',
                value: state.emergencyEnabled,
                onChanged: (_) => state.toggleEmergency(),
                icon: Icons.emergency_rounded,
                accent: AppColors.rose,
              ),
              if (state.emergencyEnabled)
                LabeledSlider(
                  label: 'Emergency reserve',
                  value: state.emergencyPct,
                  min: 1,
                  max: 15,
                  divisions: 14,
                  suffix: '%',
                  onChanged: state.setEmergencyPct,
                ),
            ],
          ),
        ),
        SidebarSection(
          title: 'Budget scope',
          subtitle: 'Currently applied overheads',
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (state.labourEnabled)
                SoftChip(label: 'Labour ${state.labourPct.round()}%', icon: Icons.engineering_rounded),
              if (state.contingencyEnabled)
                SoftChip(
                  label: 'Contingency ${state.contingencyPct.round()}%',
                  icon: Icons.savings_rounded,
                  color: AppColors.teal,
                  tint: AppColors.tealSoft,
                ),
              if (state.gstEnabled)
                SoftChip(
                  label: 'GST ${state.gstPct.round()}%',
                  icon: Icons.receipt_long_rounded,
                  color: AppColors.violet,
                  tint: AppColors.violetSoft,
                ),
              if (state.emergencyEnabled)
                SoftChip(
                  label: 'Emergency ${state.emergencyPct.round()}%',
                  icon: Icons.emergency_rounded,
                  color: AppColors.rose,
                  tint: AppColors.roseSoft,
                ),
              if (!state.labourEnabled &&
                  !state.contingencyEnabled &&
                  !state.gstEnabled &&
                  !state.emergencyEnabled)
                const SoftChip(
                  label: 'Materials only',
                  icon: Icons.inventory_2_rounded,
                  color: AppColors.inkSecondary,
                  tint: AppColors.canvasDeep,
                ),
            ],
          ),
        ),
        SidebarSection(
          title: 'Priority signal',
          subtitle: 'Highest-risk ward in scope',
          child: _WorstWardCard(state: state),
        ),
      ],
    );
  }
}

class _WorstWardCard extends StatelessWidget {
  const _WorstWardCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final stats = [...state.wardStats]
      ..sort((a, b) => b.riskIndex.compareTo(a.riskIndex));
    if (stats.isEmpty || stats.first.assetCount == 0) {
      return const Text(
        'Add assets to surface a ward risk signal.',
        style: TextStyle(fontSize: 10.5, color: AppColors.inkMuted),
      );
    }
    final worst = stats.first;
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.roseSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.rose.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber_rounded, size: 15, color: AppColors.rose),
              const SizedBox(width: 6),
              Text(
                'Ward ${worst.wardNumber}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.rose,
                ),
              ),
              const Spacer(),
              Pill(
                label: '${worst.riskIndex.toStringAsFixed(0)}/100',
                color: AppColors.rose,
                tint: Colors.white,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            '${worst.damagedCount} damaged assets · ${worst.openGrievances} open tickets',
            style: const TextStyle(
              fontSize: 10,
              height: 1.45,
              color: AppColors.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClearMini extends StatelessWidget {
  const _ClearMini({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: const Text('Clear', style: TextStyle(fontSize: 10)),
    );
  }
}
