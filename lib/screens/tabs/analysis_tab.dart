import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/csv_exports.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/web_download.dart';
import '../../models/analytics_models.dart';
import '../../models/enums.dart';
import '../../providers/app_state_provider.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/badges.dart';
import '../../widgets/common/controls.dart';
import '../../widgets/common/dialogs.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/metrics.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/tab_layout.dart';

class AnalysisTab extends StatelessWidget {
  const AnalysisTab({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final estimate = state.repairEstimate;
    final scopedAssets = state.analysisAssets;
    final damagedPopulation = scopedAssets
        .where((asset) => asset.isDamaged)
        .fold(0, (sum, asset) => sum + asset.populationServed);
    final damageLoad = scopedAssets.isEmpty
        ? 0.0
        : state.damagedCount / scopedAssets.length * 100;

    return TabCanvas(
      children: [
        PageHeader(
          eyebrow: 'Intelligence hub',
          title: 'Village infrastructure analysis',
          subtitle:
              '${scopedAssets.length} assets in scope · ${state.wardNumbers.length} wards · '
              'live cost model powered by the government price registry.',
          icon: Icons.insights_rounded,
          trailing: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SoftChip(
                label: state.wardFilter.isEmpty
                    ? 'All wards'
                    : '${state.wardFilter.length} wards',
                icon: Icons.grid_view_rounded,
              ),
              SoftChip(
                label: state.categoryFilter.isEmpty
                    ? 'All categories'
                    : '${state.categoryFilter.length} categories',
                icon: Icons.filter_alt_rounded,
                color: AppColors.teal,
                tint: AppColors.tealSoft,
              ),
              FilledButton.icon(
                onPressed: () {
                  downloadTextFile(
                    fileName: 'village_asset_map_repair_estimate.csv',
                    content: CsvExports.repairEstimate(estimate),
                  );
                  showToast(context, 'Repair estimate exported as CSV.');
                },
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                icon: const Icon(Icons.download_rounded, size: 16),
                label: const Text(
                  'Download estimate',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        _ScopeStrip(state: state),
        AdaptiveGrid(
          children: [
            KpiCard(
              label: 'Estimated repair budget',
              value: Formatters.compactInr(estimate.total),
              icon: Icons.currency_rupee_rounded,
              accent: AppColors.emerald,
              tint: AppColors.emeraldSoft,
              caption:
                  '${estimate.damagedAssets} damaged assets · ${estimate.lineItems.length} materials',
            ),
            KpiCard(
              label: 'Critical failures',
              value: '${state.criticalCount}',
              icon: Icons.error_rounded,
              accent: AppColors.rose,
              tint: AppColors.roseSoft,
              caption: 'Immediate field mobilisation required',
            ),
            KpiCard(
              label: 'Damage load',
              value: Formatters.percent(damageLoad),
              icon: Icons.build_circle_rounded,
              accent: AppColors.amber,
              tint: AppColors.amberSoft,
              caption:
                  '${state.damagedCount} of ${scopedAssets.length} assets in scope',
            ),
            KpiCard(
              label: 'Population at risk',
              value: Formatters.compactNumber(damagedPopulation),
              icon: Icons.groups_rounded,
              accent: AppColors.indigo,
              tint: AppColors.indigoSoft,
              caption: 'Residents served by damaged assets',
            ),
          ],
        ),
        AdaptiveSplit(
          firstFlex: 3,
          secondFlex: 2,
          first: _RepairEstimatorCard(state: state, estimate: estimate),
          second: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _BudgetCompositionCard(estimate: estimate),
              const SizedBox(height: 16),
              _ComplaintInflowCard(state: state),
            ],
          ),
        ),
        AdaptiveSplit(
          firstFlex: 3,
          secondFlex: 2,
          first: _FailureAnalysisCard(state: state),
          second: _WardRiskCard(state: state),
        ),
        _PriorityQueueCard(state: state),
        _ExecutiveInsightCard(state: state),
      ],
    );
  }
}

class _ScopeStrip extends StatelessWidget {
  const _ScopeStrip({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final parts = <Widget>[
      SoftChip(
        label: state.wardFilter.isEmpty
            ? 'All wards in view'
            : 'Wards ${state.wardFilter.toList()..sort()}',
        icon: Icons.location_city_rounded,
      ),
      SoftChip(
        label: state.categoryFilter.isEmpty
            ? 'Every asset category'
            : '${state.categoryFilter.length} categories selected',
        icon: Icons.category_rounded,
        color: AppColors.teal,
        tint: AppColors.tealSoft,
      ),
      SoftChip(
        label: state.labourEnabled || state.gstEnabled
            ? 'Loaded budget model'
            : 'Materials only',
        icon: Icons.calculate_rounded,
        color: AppColors.violet,
        tint: AppColors.violetSoft,
      ),
      SoftChip(
        label: '${state.priorityAssets.length} priority assets',
        icon: Icons.priority_high_rounded,
        color: AppColors.rose,
        tint: AppColors.roseSoft,
      ),
    ];

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 7,
              runSpacing: 7,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: parts,
            ),
          ),
          if (state.wardFilter.isNotEmpty || state.categoryFilter.isNotEmpty)
            TextButton.icon(
              onPressed: state.resetAnalysisFilters,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(Icons.restart_alt_rounded, size: 14),
              label: const Text(
                'Clear scope',
                style: TextStyle(fontSize: 10.5),
              ),
            ),
        ],
      ),
    );
  }
}

class _RepairEstimatorCard extends StatelessWidget {
  const _RepairEstimatorCard({required this.state, required this.estimate});

  final AppState state;
  final RepairEstimate estimate;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Automated repair cost estimator',
            subtitle:
                'Damaged assets × registry unit cost + configured overheads.',
            icon: Icons.calculate_rounded,
            iconColor: AppColors.emerald,
            trailing: Pill(
              label: '${estimate.lineItems.length} materials',
              color: AppColors.emerald,
              tint: AppColors.emeraldSoft,
              dense: true,
              icon: Icons.inventory_2_rounded,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _BudgetChip(
                label: 'Labour ${state.labourPct.round()}%',
                active: state.labourEnabled,
                icon: Icons.engineering_rounded,
                color: AppColors.indigo,
              ),
              _BudgetChip(
                label: 'Contingency ${state.contingencyPct.round()}%',
                active: state.contingencyEnabled,
                icon: Icons.savings_rounded,
                color: AppColors.teal,
              ),
              _BudgetChip(
                label: 'GST ${state.gstPct.round()}%',
                active: state.gstEnabled,
                icon: Icons.receipt_long_rounded,
                color: AppColors.violet,
              ),
              _BudgetChip(
                label: 'Emergency ${state.emergencyPct.round()}%',
                active: state.emergencyEnabled,
                icon: Icons.emergency_rounded,
                color: AppColors.rose,
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (estimate.isEmpty)
            const EmptyState(
              icon: Icons.verified_rounded,
              title: 'No repair liability in this scope',
              message: 'Every asset in the selected wards and categories is operational. Adjust the filters to review the wider village.',
              compact: true,
            )
          else ...[
            _EstimateHeaderRow(),
            const SizedBox(height: 2),
            for (final item in estimate.lineItems)
              _EstimateLineRow(key: ValueKey(item.materialName), item: item),
            const SizedBox(height: 12),
            _EstimateTotals(state: state, estimate: estimate),
          ],
        ],
      ),
    );
  }
}

class _BudgetChip extends StatelessWidget {
  const _BudgetChip({
    required this.label,
    required this.active,
    required this.icon,
    required this.color,
  });

  final String label;
  final bool active;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: active ? color.withValues(alpha: 0.08) : AppColors.canvasDeep,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: active ? color.withValues(alpha: 0.24) : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            active
                ? Icons.check_circle_rounded
                : Icons.remove_circle_outline_rounded,
            size: 11,
            color: active ? color : AppColors.inkMuted,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: active ? color : AppColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _EstimateHeaderRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontSize: 9,
      fontWeight: FontWeight.w800,
      letterSpacing: 0.7,
      color: AppColors.inkMuted,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 2),
      child: Row(
        children: [
          const Expanded(flex: 5, child: Text('MATERIAL', style: style)),
          const Expanded(
            flex: 2,
            child: Text('QTY', textAlign: TextAlign.right, style: style),
          ),
          const Expanded(
            flex: 2,
            child: Text('UNIT', textAlign: TextAlign.right, style: style),
          ),
          const Expanded(
            flex: 3,
            child: Text('AMOUNT', textAlign: TextAlign.right, style: style),
          ),
        ],
      ),
    );
  }
}

class _EstimateLineRow extends StatelessWidget {
  const _EstimateLineRow({super.key, required this.item});

  final RepairLineItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.canvasDeep)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.materialName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  '${item.category} · ${item.assetCount} damaged assets',
                  style: const TextStyle(
                    fontSize: 9.5,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              '${item.quantity} ${item.unit}',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: AppColors.inkSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              Formatters.inr(item.unitCost),
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.inkSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              Formatters.inr(item.amount),
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EstimateTotals extends StatelessWidget {
  const _EstimateTotals({required this.state, required this.estimate});

  final AppState state;
  final RepairEstimate estimate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          InfoRow(
            label: 'Materials subtotal',
            value: Formatters.inr(estimate.materialsSubtotal),
            bold: true,
          ),
          if (state.labourEnabled)
            InfoRow(
              label: 'Labour & deployment (${state.labourPct.round()}%)',
              value: Formatters.inr(estimate.labour),
            ),
          if (state.contingencyEnabled)
            InfoRow(
              label: 'Contingency reserve (${state.contingencyPct.round()}%)',
              value: Formatters.inr(estimate.contingency),
            ),
          if (state.emergencyEnabled)
            InfoRow(
              label: 'Emergency mobilisation (${state.emergencyPct.round()}%)',
              value: Formatters.inr(estimate.emergency),
            ),
          if (state.gstEnabled)
            InfoRow(
              label: 'GST (${state.gstPct.round()}%)',
              value: Formatters.inr(estimate.gst),
            ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 7),
            child: Divider(height: 1),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            decoration: BoxDecoration(
              gradient: AppColors.emeraldGradient,
              borderRadius: BorderRadius.circular(9),
              boxShadow: AppColors.cardShadow,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Colors.white,
                  size: 17,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ESTIMATED TOTAL',
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                          color: Colors.white70,
                        ),
                      ),
                      Text(
                        'Ready for budget sanction',
                        style: TextStyle(fontSize: 9.5, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                Text(
                  Formatters.inr(estimate.total),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetCompositionCard extends StatelessWidget {
  const _BudgetCompositionCard({required this.estimate});

  final RepairEstimate estimate;

  @override
  Widget build(BuildContext context) {
    final slices = <_Slice>[
      _Slice('Materials', estimate.materialsSubtotal, AppColors.indigo),
      _Slice('Labour', estimate.labour, AppColors.emerald),
      _Slice('Contingency', estimate.contingency, AppColors.teal),
      _Slice('Emergency', estimate.emergency, AppColors.rose),
      _Slice('GST', estimate.gst, AppColors.violet),
    ].where((slice) => slice.value > 0).toList();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(
            title: 'Budget composition',
            subtitle: 'How the estimate is assembled',
            icon: Icons.donut_large_rounded,
            iconColor: AppColors.violet,
            compact: true,
          ),
          const SizedBox(height: 10),
          if (slices.isEmpty)
            const EmptyState(
              icon: Icons.donut_large_rounded,
              title: 'No estimate yet',
              message:
                  'Add damaged assets or enable overheads to build the model.',
              compact: true,
            )
          else ...[
            SizedBox(
              height: 172,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      sectionsSpace: 3,
                      centerSpaceRadius: 50,
                      centerSpaceColor: AppColors.surface,
                      sections: slices
                          .map(
                            (slice) => PieChartSectionData(
                              value: slice.value,
                              color: slice.color,
                              radius: 28,
                              showTitle: false,
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'TOTAL',
                        style: TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                          color: AppColors.inkMuted,
                        ),
                      ),
                      Text(
                        Formatters.compactInr(estimate.total),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            for (final slice in slices)
              _LegendRow(
                label: slice.label,
                value: Formatters.inr(slice.value),
                color: slice.color,
                share: estimate.total == 0
                    ? 0
                    : slice.value / estimate.total * 100,
              ),
          ],
        ],
      ),
    );
  }
}

class _Slice {
  const _Slice(this.label, this.value, this.color);

  final String label;
  final double value;
  final Color color;
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.label,
    required this.value,
    required this.color,
    required this.share,
  });

  final String label;
  final String value;
  final Color color;
  final double share;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: AppColors.inkSecondary,
              ),
            ),
          ),
          Text(
            '${share.toStringAsFixed(0)}%',
            style: const TextStyle(fontSize: 9, color: AppColors.inkMuted),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 74,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ComplaintInflowCard extends StatelessWidget {
  const _ComplaintInflowCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final points = state.grievanceInflowChart;
    final total = points.fold(0.0, (sum, point) => sum + point.value);
    final maxValue = points.fold(
      1.0,
      (max, point) => point.value > max ? point.value : max,
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Complaint inflow',
            subtitle: 'Last 7 days · ${total.toInt()} tickets',
            icon: Icons.show_chart_rounded,
            iconColor: AppColors.amber,
            compact: true,
            trailing: Pill(
              label: '${state.openGrievanceCount} open',
              color: AppColors.amber,
              tint: AppColors.amberSoft,
              dense: true,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 142,
            child: BarChart(
              BarChartData(
                maxY: maxValue + 1,
                alignment: BarChartAlignment.spaceAround,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 1,
                  getDrawingHorizontalLine: (_) =>
                      const FlLine(color: AppColors.canvasDeep, strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= points.length) {
                          return const SizedBox.shrink();
                        }
                        return SideTitleWidget(
                          meta: meta,
                          space: 4,
                          child: Text(
                            points[index].label,
                            style: const TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.inkMuted,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => AppColors.ink,
                    tooltipBorderRadius: BorderRadius.circular(7),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      return BarTooltipItem(
                        '${points[group.x].label} · ${rod.toY.toInt()} tickets',
                        const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    },
                  ),
                ),
                barGroups: [
                  for (var index = 0; index < points.length; index++)
                    BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: points[index].value,
                          width: 16,
                          color: AppColors.indigo,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: maxValue + 1,
                            color: AppColors.canvasDeep,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FailureAnalysisCard extends StatelessWidget {
  const _FailureAnalysisCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final points = state.categoryHealthChart;
    final maxValue = points.fold(
      1.0,
      (max, point) => point.value > max ? point.value : max,
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(
            title: 'Failure analysis by category',
            subtitle: 'Total registered assets vs damaged assets',
            icon: Icons.bar_chart_rounded,
            iconColor: AppColors.rose,
            compact: true,
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 230,
            child: BarChart(
              BarChartData(
                maxY: maxValue + 2,
                alignment: BarChartAlignment.spaceAround,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 2,
                  getDrawingHorizontalLine: (_) =>
                      const FlLine(color: AppColors.canvasDeep, strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 26,
                      interval: 2,
                      getTitlesWidget: (value, meta) => SideTitleWidget(
                        meta: meta,
                        space: 5,
                        child: Text(
                          value.toInt().toString(),
                          style: const TextStyle(
                            fontSize: 9,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= points.length) {
                          return const SizedBox.shrink();
                        }
                        return SideTitleWidget(
                          meta: meta,
                          space: 6,
                          child: Text(
                            _shortLabel(points[index].label),
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => AppColors.ink,
                    tooltipBorderRadius: BorderRadius.circular(7),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final point = points[group.x];
                      return BarTooltipItem(
                        '${point.label}\n${rodIndex == 0 ? 'Registered' : 'Damaged'}: ${rod.toY.toInt()}',
                        const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    },
                  ),
                ),
                barGroups: [
                  for (var index = 0; index < points.length; index++)
                    BarChartGroupData(
                      x: index,
                      barsSpace: 3,
                      barRods: [
                        BarChartRodData(
                          toY: points[index].value,
                          width: 11,
                          color: AppColors.indigo.withValues(alpha: 0.22),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(3),
                          ),
                        ),
                        BarChartRodData(
                          toY: points[index].secondary,
                          width: 11,
                          color: AppColors.rose,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(3),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: const [
              DotLabel(
                color: AppColors.indigo,
                label: 'Registered assets',
                bold: true,
              ),
              SizedBox(width: 16),
              DotLabel(
                color: AppColors.rose,
                label: 'Damaged assets',
                bold: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ConditionTile(
                  label: 'Operational',
                  count: state.operationalCount,
                  color: AppColors.emerald,
                  tint: AppColors.emeraldSoft,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ConditionTile(
                  label: 'Needs repair',
                  count: state.needsRepairCount,
                  color: AppColors.amber,
                  tint: AppColors.amberSoft,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ConditionTile(
                  label: 'Critical',
                  count: state.criticalCount,
                  color: AppColors.rose,
                  tint: AppColors.roseSoft,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _shortLabel(String label) {
    return switch (label) {
      'Sanitation' => 'Sanit.',
      'Schools' => 'School',
      'Bridges' => 'Bridge',
      _ => label,
    };
  }
}

class _ConditionTile extends StatelessWidget {
  const _ConditionTile({
    required this.label,
    required this.count,
    required this.color,
    required this.tint,
  });

  final String label;
  final int count;
  final Color color;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: color,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: color.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}

class _WardRiskCard extends StatelessWidget {
  const _WardRiskCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final stats = [...state.wardStats]
      ..sort((a, b) => b.riskIndex.compareTo(a.riskIndex));

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(
            title: 'Ward risk profile',
            subtitle: 'Weighted condition and population exposure',
            icon: Icons.location_city_rounded,
            iconColor: AppColors.amber,
            compact: true,
          ),
          const SizedBox(height: 12),
          if (stats.isEmpty)
            const EmptyState(
              icon: Icons.location_city_rounded,
              title: 'No wards in scope',
              message: 'Select a ward to inspect its risk profile.',
              compact: true,
            )
          else
            for (final stat in stats) _WardRiskRow(stat: stat),
        ],
      ),
    );
  }
}

class _WardRiskRow extends StatelessWidget {
  const _WardRiskRow({required this.stat});

  final WardStat stat;

  @override
  Widget build(BuildContext context) {
    final color = stat.riskIndex >= 60
        ? AppColors.rose
        : stat.riskIndex >= 30
        ? AppColors.amber
        : AppColors.emerald;
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withValues(alpha: 0.2)),
            ),
            child: Text(
              'W${stat.wardNumber}',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MiniProgress(
                  label:
                      '${stat.assetCount} assets · ${stat.openGrievances} open tickets',
                  value: stat.riskIndex,
                  color: color,
                  caption: '${stat.riskIndex.toStringAsFixed(0)}',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PriorityQueueCard extends StatelessWidget {
  const _PriorityQueueCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final queue = state.priorityAssets;

    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Priority resolution queue',
            subtitle: 'Condition, population exposure and open complaints',
            icon: Icons.flag_rounded,
            iconColor: AppColors.rose,
            trailing: Pill(
              label: 'Top ${queue.length}',
              color: AppColors.rose,
              tint: AppColors.roseSoft,
              dense: true,
              icon: Icons.priority_high_rounded,
            ),
          ),
          const SizedBox(height: 14),
          if (queue.isEmpty)
            const EmptyState(
              icon: Icons.flag_rounded,
              title: 'No priority assets',
              message: 'Register assets or widen the ward filter to build the queue.',
              compact: true,
            )
          else ...[
            LayoutBuilder(
              builder: (context, constraints) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (constraints.maxWidth >= 620) const _PriorityHeader(),
                    for (var index = 0; index < queue.length; index++)
                      _PriorityRow(
                        key: ValueKey(queue[index].asset.id),
                        rank: index + 1,
                        entry: queue[index],
                        state: state,
                      ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _PriorityHeader extends StatelessWidget {
  const _PriorityHeader();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontSize: 9,
      fontWeight: FontWeight.w800,
      letterSpacing: 0.7,
      color: AppColors.inkMuted,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: const Row(
        children: [
          SizedBox(width: 28, child: Text('#', style: style)),
          Expanded(flex: 5, child: Text('ASSET', style: style)),
          SizedBox(width: 72, child: Text('RISK', style: style)),
          SizedBox(width: 96, child: Text('CONDITION', style: style)),
          SizedBox(width: 56, child: Text('TICKETS', style: style)),
          SizedBox(width: 66, child: Text('ACTION', style: style)),
        ],
      ),
    );
  }
}

class _PriorityRow extends StatelessWidget {
  const _PriorityRow({
    super.key,
    required this.rank,
    required this.entry,
    required this.state,
  });

  final int rank;
  final PriorityAsset entry;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final bandColor = switch (entry.riskBand) {
      'Severe' => AppColors.rose,
      'High' => AppColors.orange,
      'Moderate' => AppColors.amber,
      _ => AppColors.emerald,
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => state.focusAsset(entry.asset, switchToMap: true),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.canvasDeep)),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 620) {
                return _buildCard(bandColor);
              }
              return _buildRow(bandColor);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCard(Color bandColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: rank <= 3
                    ? bandColor.withValues(alpha: 0.12)
                    : AppColors.canvasDeep,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '$rank',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: rank <= 3 ? bandColor : AppColors.inkMuted,
                ),
              ),
            ),
            const SizedBox(width: 9),
            IconTile(
              icon: entry.asset.category.icon,
              color: entry.asset.category.color,
              tint: entry.asset.category.tint,
              size: 32,
              iconSize: 16,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.asset.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'Ward ${entry.asset.wardNumber} · ${Formatters.compactNumber(entry.asset.populationServed)} served',
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  entry.score.toStringAsFixed(0),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: bandColor,
                  ),
                ),
                Pill(
                  label: entry.riskBand,
                  color: bandColor,
                  tint: bandColor.withValues(alpha: 0.08),
                  dense: true,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 9),
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConditionBadge(entry.asset.condition, dense: true),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.confirmation_number_outlined,
                  size: 12,
                  color: AppColors.inkMuted,
                ),
                const SizedBox(width: 4),
                Text(
                  '${entry.openGrievances} open tickets',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: entry.openGrievances > 0
                        ? AppColors.rose
                        : AppColors.inkMuted,
                  ),
                ),
              ],
            ),
            OutlinedButton.icon(
              onPressed: () => state.focusAsset(entry.asset, switchToMap: true),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 30),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              icon: const Icon(Icons.my_location_rounded, size: 12),
              label: const Text('Locate', style: TextStyle(fontSize: 10)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRow(Color bandColor) {
    return Row(
      children: [
        SizedBox(
          width: 28,
          child: Container(
            width: 21,
            height: 21,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: rank <= 3
                  ? bandColor.withValues(alpha: 0.12)
                  : AppColors.canvasDeep,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '$rank',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: rank <= 3 ? bandColor : AppColors.inkMuted,
              ),
            ),
          ),
        ),
        Expanded(
          flex: 5,
          child: Row(
            children: [
              IconTile(
                icon: entry.asset.category.icon,
                color: entry.asset.category.color,
                tint: entry.asset.category.tint,
                size: 30,
                iconSize: 15,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.asset.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      'Ward ${entry.asset.wardNumber} · ${Formatters.compactNumber(entry.asset.populationServed)} served',
                      style: const TextStyle(
                        fontSize: 9.5,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          width: 72,
          child: Row(
            children: [
              Text(
                entry.score.toStringAsFixed(0),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: bandColor,
                ),
              ),
              const SizedBox(width: 4),
              Pill(
                label: entry.riskBand,
                color: bandColor,
                tint: bandColor.withValues(alpha: 0.08),
                dense: true,
              ),
            ],
          ),
        ),
        SizedBox(
          width: 96,
          child: ConditionBadge(entry.asset.condition, dense: true),
        ),
        SizedBox(
          width: 56,
          child: Text(
            '${entry.openGrievances}',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: entry.openGrievances > 0
                  ? AppColors.rose
                  : AppColors.inkMuted,
            ),
          ),
        ),
        SizedBox(
          width: 66,
          child: OutlinedButton.icon(
            onPressed: () => state.focusAsset(entry.asset, switchToMap: true),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 30),
              padding: const EdgeInsets.symmetric(horizontal: 7),
            ),
            icon: const Icon(Icons.my_location_rounded, size: 12),
            label: const Text('Locate', style: TextStyle(fontSize: 9.5)),
          ),
        ),
      ],
    );
  }
}

class _ExecutiveInsightCard extends StatelessWidget {
  const _ExecutiveInsightCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.indigoMist,
            Color(0xFFF8FAFC),
            AppColors.emeraldSoft,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.indigo.withValues(alpha: 0.14)),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: AppColors.indigoGradient,
              borderRadius: BorderRadius.circular(12),
              boxShadow: AppColors.fabShadow,
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Executive insight',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Pill(
                      label: 'Auto-generated',
                      color: AppColors.indigo,
                      tint: Colors.white.withValues(alpha: 0.7),
                      dense: true,
                      icon: Icons.bolt_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  state.executiveInsight,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.65,
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => state.setTab(AdminTab.grievances),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 11),
                        backgroundColor: Colors.white.withValues(alpha: 0.7),
                      ),
                      icon: const Icon(
                        Icons.notifications_active_rounded,
                        size: 14,
                      ),
                      label: const Text(
                        'Open grievances',
                        style: TextStyle(fontSize: 10.5),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => state.setTab(AdminTab.inventory),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 11),
                        backgroundColor: Colors.white.withValues(alpha: 0.7),
                      ),
                      icon: const Icon(Icons.inventory_2_rounded, size: 14),
                      label: const Text(
                        'Review inventory',
                        style: TextStyle(fontSize: 10.5),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
