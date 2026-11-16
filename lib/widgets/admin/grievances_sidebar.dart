import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/csv_exports.dart';

import '../../core/utils/web_download.dart';
import '../../models/enums.dart';
import '../../providers/app_state_provider.dart';

import '../common/controls.dart';
import '../common/dialogs.dart';
import '../common/metrics.dart';
import '../common/tab_layout.dart';

class GrievancesSidebar extends StatelessWidget {
  const GrievancesSidebar({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final summary = state.grievanceSummary;

    return SidebarPanel(
      width: 306,
      footer: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                final assetsById = {for (final a in state.assets) a.id: a};
                downloadTextFile(
                  fileName: 'village_asset_map_grievances.csv',
                  content: CsvExports.grievances(state.grievances, assetsById: assetsById),
                );
                showToast(context, 'Grievance register exported as CSV.');
              },
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
              icon: const Icon(Icons.download_rounded, size: 15),
              label: const Text('Export grievance register', style: TextStyle(fontSize: 11)),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: () {
                state.setGrievanceStatusFilter(null);
                state.setMinUrgency(1);
                state.setGrievanceSearch('');
                for (final ward in state.grievanceWardFilter.toList()) {
                  state.toggleGrievanceWard(ward);
                }
              },
              style: TextButton.styleFrom(minimumSize: const Size(0, 32)),
              icon: const Icon(Icons.restart_alt_rounded, size: 15),
              label: const Text('Reset grievance filters', style: TextStyle(fontSize: 11)),
            ),
          ),
        ],
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFEA580C), Color(0xFFE11D48)],
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: AppColors.cardShadow,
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
                    child: const Icon(Icons.notifications_active_rounded, color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TRIAGE CENTRE',
                          style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, letterSpacing: 1, color: Colors.white70),
                        ),
                        Text(
                          'Citizen grievances',
                          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, letterSpacing: -0.3, color: Colors.white),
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
                      '${summary.open} OPEN',
                      style: const TextStyle(fontSize: 7.5, fontWeight: FontWeight.w800, letterSpacing: 0.4, color: Colors.white),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '${summary.overdue} SLA-breached tickets · avg urgency ${summary.avgUrgency.toStringAsFixed(1)}/10.',
                style: const TextStyle(fontSize: 10, height: 1.5, color: Colors.white70),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: MetricTile(
                label: 'Pending',
                value: '${summary.pending}',
                icon: Icons.schedule_rounded,
                color: AppColors.amber,
                tint: AppColors.amberSoft,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: MetricTile(
                label: 'SLA breached',
                value: '${summary.overdue}',
                icon: Icons.timer_off_rounded,
                color: AppColors.rose,
                tint: AppColors.roseSoft,
              ),
            ),
          ],
        ),
        SidebarSection(
          title: 'Search complaints',
          subtitle: 'Ticket, citizen, asset or description',
          child: AppSearchField(
            hint: 'Search grievances…',
            onChanged: state.setGrievanceSearch,
            dense: true,
          ),
        ),
        SidebarSection(
          title: 'Status feed',
          subtitle: 'Tap to focus a workflow stage',
          child: Column(
            children: [
              SelectableRow(
                label: 'All tickets',
                icon: Icons.list_alt_rounded,
                count: state.grievances.length,
                selected: state.grievanceStatusFilter == null,
                onTap: () => state.setGrievanceStatusFilter(null),
                dense: true,
              ),
              ...GrievanceStatus.values.map((status) {
                final count = state.grievances.where((g) => g.status == status).length;
                return SelectableRow(
                  label: status.label,
                  meta: status.description,
                  icon: switch (status) {
                    GrievanceStatus.pending => Icons.schedule_rounded,
                    GrievanceStatus.inProgress => Icons.engineering_rounded,
                    GrievanceStatus.resolved => Icons.verified_rounded,
                  },
                  color: status.color,
                  tint: status.tint,
                  count: count,
                  selected: state.grievanceStatusFilter == status,
                  onTap: () => state.setGrievanceStatusFilter(status),
                  dense: true,
                );
              }),
            ],
          ),
        ),
        SidebarSection(
          title: 'Minimum urgency',
          subtitle: 'Filter low-priority noise',
          child: LabeledSlider(
            label: 'Urgency ≥',
            value: state.minUrgency.toDouble(),
            min: 1,
            max: 10,
            divisions: 9,
            valueLabel: '${state.minUrgency}/10',
            onChanged: (value) => state.setMinUrgency(value.round()),
          ),
        ),
        SidebarSection(
          title: 'Ward scope',
          subtitle: 'Tickets linked to assets in selected wards',
          trailing: state.grievanceWardFilter.isNotEmpty
              ? TextButton(
                  onPressed: () {
                    for (final ward in state.grievanceWardFilter.toList()) {
                      state.toggleGrievanceWard(ward);
                    }
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Clear', style: TextStyle(fontSize: 10)),
                )
              : null,
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: state.wardNumbers.map((ward) {
              final selected = state.grievanceWardFilter.contains(ward);
              final count = state.grievances.where((g) => state.linkedAsset(g)?.wardNumber == ward).length;
              return Material(
                color: selected ? AppColors.indigo : AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  onTap: () => state.toggleGrievanceWard(ward),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: selected ? AppColors.indigo : AppColors.border),
                    ),
                    child: Text(
                      'W$ward · $count',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : AppColors.inkSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        SidebarSection(
          title: 'SLA signal',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Tickets not resolved within 5 days are flagged as SLA breached. Prioritise critical + overdue items first.',
                style: TextStyle(fontSize: 10, height: 1.45, color: AppColors.inkMuted),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  SoftChip(label: '${summary.pending} pending', icon: Icons.schedule_rounded, color: AppColors.amber, tint: AppColors.amberSoft),
                  SoftChip(label: '${summary.inProgress} in progress', icon: Icons.engineering_rounded, color: AppColors.sky, tint: AppColors.skySoft),
                  SoftChip(label: '${summary.resolved} resolved', icon: Icons.verified_rounded, color: AppColors.emerald, tint: AppColors.emeraldSoft),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
