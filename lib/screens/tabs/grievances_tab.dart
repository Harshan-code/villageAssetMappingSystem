import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/csv_exports.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/web_download.dart';
import '../../models/enums.dart';
import '../../models/grievance_model.dart';
import '../../providers/app_state_provider.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/badges.dart';
import '../../widgets/common/dialogs.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/metrics.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/tab_layout.dart';

class GrievancesTab extends StatelessWidget {
  const GrievancesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final grievances = state.filteredGrievances;
    final summary = state.grievanceSummary;

    return TabCanvas(
      children: [
        PageHeader(
          eyebrow: 'Citizen grievance triage',
          title: 'Complaint queue and photo verification',
          subtitle:
              '${state.grievances.length} tickets · ${summary.open} open · '
              'verify evidence, prioritise urgency, and close the resolution loop.',
          icon: Icons.notifications_active_rounded,
          trailing: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SoftChip(
                label: '${summary.overdue} SLA breached',
                icon: Icons.timer_off_rounded,
                color: AppColors.rose,
                tint: AppColors.roseSoft,
              ),
              OutlinedButton.icon(
                onPressed: () {
                  final assetsById = {for (final a in state.assets) a.id: a};
                  downloadTextFile(
                    fileName: 'village_asset_map_grievances.csv',
                    content: CsvExports.grievances(state.grievances, assetsById: assetsById),
                  );
                  showToast(context, 'Grievance register exported.');
                },
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                icon: const Icon(Icons.download_rounded, size: 16),
                label: const Text('Export register', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
        AdaptiveGrid(
          children: [
            KpiCard(
              label: 'Open tickets',
              value: '${summary.open}',
              icon: Icons.inbox_rounded,
              accent: AppColors.amber,
              tint: AppColors.amberSoft,
              caption: 'Pending + in progress',
            ),
            KpiCard(
              label: 'SLA breached',
              value: '${summary.overdue}',
              icon: Icons.timer_off_rounded,
              accent: AppColors.rose,
              tint: AppColors.roseSoft,
              caption: 'Unresolved for 5+ days',
            ),
            KpiCard(
              label: 'Average urgency',
              value: summary.avgUrgency.toStringAsFixed(1),
              icon: Icons.priority_high_rounded,
              accent: AppColors.orange,
              tint: AppColors.orangeSoft,
              caption: 'Scale of 1–10 across all tickets',
            ),
            KpiCard(
              label: 'Resolved rate',
              value: Formatters.percent(state.resolutionRate),
              icon: Icons.verified_rounded,
              accent: AppColors.emerald,
              tint: AppColors.emeraldSoft,
              caption: '${summary.resolved} closed tickets',
            ),
          ],
        ),
        _GrievanceScopeBar(state: state, visibleCount: grievances.length),
        AppCard(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(
                title: 'Complaint triage table',
                subtitle: 'Inspect photo evidence, contact citizens, and move ticket status.',
                icon: Icons.fact_check_rounded,
                iconColor: AppColors.indigo,
                trailing: Pill(
                  label: '${grievances.length} shown',
                  color: AppColors.indigo,
                  tint: AppColors.indigoSoft,
                  dense: true,
                  icon: Icons.filter_list_rounded,
                ),
              ),
              const SizedBox(height: 14),
              if (grievances.isEmpty)
                const EmptyState(
                  icon: Icons.inbox_rounded,
                  title: 'No grievances match this view',
                  message: 'Clear filters or wait for citizen reports to arrive through the portal.',
                  compact: true,
                )
              else ...[
                LayoutBuilder(
                  builder: (context, constraints) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (constraints.maxWidth >= 700) const _GrievanceHeader(),
                        for (final grievance in grievances)
                          _GrievanceRow(
                            key: ValueKey(grievance.id),
                            grievance: grievance,
                            assetName: state.linkedAsset(grievance)?.name ?? 'Unlinked asset',
                            ward: state.linkedAsset(grievance)?.wardNumber,
                            onInspect: () => _showInspector(context, grievance),
                            onLocate: state.linkedAsset(grievance) == null
                                ? null
                                : () => state.focusAsset(state.linkedAsset(grievance)!,
                                    switchToMap: true),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showInspector(BuildContext context, Grievance grievance) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _GrievanceInspectorDialog(grievanceId: grievance.id),
    );
  }
}

class _GrievanceScopeBar extends StatelessWidget {
  const _GrievanceScopeBar({required this.state, required this.visibleCount});

  final AppState state;
  final int visibleCount;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Wrap(
        spacing: 7,
        runSpacing: 7,
        children: [
          SoftChip(label: '$visibleCount results', icon: Icons.filter_list_rounded),
          if (state.grievanceStatusFilter != null)
            SoftChip(
              label: state.grievanceStatusFilter!.label,
              icon: Icons.flag_rounded,
              color: state.grievanceStatusFilter!.color,
              tint: state.grievanceStatusFilter!.tint,
              onTap: () => state.setGrievanceStatusFilter(state.grievanceStatusFilter),
            ),
          if (state.minUrgency > 1)
            SoftChip(
              label: 'Urgency ≥ ${state.minUrgency}',
              icon: Icons.priority_high_rounded,
              color: AppColors.orange,
              tint: AppColors.orangeSoft,
              onTap: () => state.setMinUrgency(1),
            ),
          for (final ward in (state.grievanceWardFilter.toList()..sort()))
            SoftChip(
              label: 'Ward $ward',
              icon: Icons.location_city_rounded,
              color: AppColors.teal,
              tint: AppColors.tealSoft,
              onTap: () => state.toggleGrievanceWard(ward),
            ),
          if (state.grievanceSearch.trim().isNotEmpty)
            SoftChip(
              label: 'Search: ${state.grievanceSearch.trim()}',
              icon: Icons.search_rounded,
              color: AppColors.violet,
              tint: AppColors.violetSoft,
              onTap: () => state.setGrievanceSearch(''),
            ),
        ],
      ),
    );
  }
}

class _GrievanceHeader extends StatelessWidget {
  const _GrievanceHeader();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 0.6, color: AppColors.inkMuted);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: const Row(
        children: [
          Expanded(flex: 3, child: Text('TICKET / CITIZEN', style: style)),
          Expanded(flex: 4, child: Text('ISSUE', style: style)),
          Expanded(flex: 2, child: Text('ASSET', style: style)),
          SizedBox(width: 76, child: Text('URGENCY', style: style)),
          SizedBox(width: 110, child: Text('STATUS', style: style)),
          SizedBox(width: 92, child: Text('ACTIONS', textAlign: TextAlign.right, style: style)),
        ],
      ),
    );
  }
}

class _GrievanceRow extends StatelessWidget {
  const _GrievanceRow({
    super.key,
    required this.grievance,
    required this.assetName,
    required this.ward,
    required this.onInspect,
    required this.onLocate,
  });

  final Grievance grievance;
  final String assetName;
  final int? ward;
  final VoidCallback onInspect;
  final VoidCallback? onLocate;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final body = constraints.maxWidth < 700 ? _buildCard() : _buildRow();
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onInspect,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.canvasDeep)),
              ),
              child: body,
            ),
          ),
        );
      },
    );
  }

  Widget _ticketLine() {
    return Row(
      children: [
        Flexible(
          child: Text(
            grievance.ticketCode,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ),
        if (grievance.isOverdue) ...[
          const SizedBox(width: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
            decoration: BoxDecoration(
              color: AppColors.roseSoft,
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              'SLA',
              style: TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.w800,
                color: AppColors.rose,
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// Stacked complaint card used below the tablet breakpoint.
  Widget _buildCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ticketLine(),
                  const SizedBox(height: 2),
                  Text(
                    grievance.citizenName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10.5, color: AppColors.inkSecondary),
                  ),
                  Text(
                    Formatters.relative(grievance.createdAt),
                    style: const TextStyle(fontSize: 9.5, color: AppColors.inkMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                UrgencyBadge(grievance.urgencyScore, dense: true),
                const SizedBox(height: 5),
                GrievanceStatusBadge(grievance.status, dense: true),
              ],
            ),
          ],
        ),
        const SizedBox(height: 9),
        Text(
          grievance.description,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, height: 1.45, color: AppColors.ink),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _RowFact(
              icon: Icons.location_on_outlined,
              label: ward == null ? assetName : '$assetName · Ward $ward',
            ),
            if (grievance.hasPhoto)
              const _RowFact(
                icon: Icons.photo_camera_outlined,
                label: 'Photo attached',
                color: AppColors.emerald,
              ),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton.icon(
              onPressed: onInspect,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              icon: const Icon(Icons.fact_check_outlined, size: 15),
              label: const Text('Inspect', style: TextStyle(fontSize: 11)),
            ),
            const SizedBox(width: 2),
            TextButton.icon(
              onPressed: onLocate,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                foregroundColor: onLocate == null ? AppColors.inkFaint : AppColors.indigo,
              ),
              icon: const Icon(Icons.my_location_rounded, size: 15),
              label: const Text('Locate', style: TextStyle(fontSize: 11)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ticketLine(),
              const SizedBox(height: 2),
              Text(grievance.citizenName, style: const TextStyle(fontSize: 10.5, color: AppColors.inkSecondary)),
              Text(Formatters.relative(grievance.createdAt), style: const TextStyle(fontSize: 9.5, color: AppColors.inkMuted)),
            ],
          ),
        ),
        Expanded(
          flex: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                grievance.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10.5, height: 1.45, color: AppColors.ink),
              ),
              const SizedBox(height: 4),
              if (grievance.hasPhoto)
                const Row(
                  children: [
                    Icon(Icons.photo_camera_outlined, size: 11, color: AppColors.emerald),
                    SizedBox(width: 3),
                    Text('Photo attached', style: TextStyle(fontSize: 9, color: AppColors.emerald, fontWeight: FontWeight.w600)),
                  ],
                ),
            ],
          ),
        ),
        Expanded(
          flex: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(assetName, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.inkSecondary)),
              if (ward != null)
                Text('Ward $ward', style: const TextStyle(fontSize: 9.5, color: AppColors.inkMuted)),
            ],
          ),
        ),
        SizedBox(width: 76, child: UrgencyBadge(grievance.urgencyScore, dense: true)),
        SizedBox(width: 110, child: GrievanceStatusBadge(grievance.status, dense: true)),
        SizedBox(
          width: 92,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                onPressed: onInspect,
                tooltip: 'Inspect complaint',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.visibility_outlined, size: 16),
              ),
              IconButton(
                onPressed: onLocate,
                tooltip: onLocate == null ? 'No linked asset' : 'Locate linked asset',
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.my_location_rounded, size: 16, color: onLocate == null ? AppColors.inkFaint : AppColors.indigo),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RowFact extends StatelessWidget {
  const _RowFact({required this.icon, required this.label, this.color});

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color ?? AppColors.inkMuted),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: color ?? AppColors.inkSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _GrievanceInspectorDialog extends StatefulWidget {
  const _GrievanceInspectorDialog({required this.grievanceId});

  final String grievanceId;

  @override
  State<_GrievanceInspectorDialog> createState() => _GrievanceInspectorDialogState();
}

class _GrievanceInspectorDialogState extends State<_GrievanceInspectorDialog> {
  bool _updating = false;

  Future<void> _setStatus(Grievance grievance, GrievanceStatus status) async {
    setState(() => _updating = true);
    final ok = await context.read<AppState>().updateGrievanceStatus(grievance, status);
    if (!mounted) return;
    setState(() => _updating = false);
    showToast(
      context,
      ok ? '${grievance.ticketCode} moved to ${status.label}.' : (context.read<AppState>().error ?? 'Update failed.'),
      isError: !ok,
    );
  }

  Future<void> _call(String number) async {
    final digits = number.replaceAll(RegExp(r'[^+\d]'), '');
    if (digits.isEmpty) {
      showToast(context, 'No contact number available.', isError: true);
      return;
    }
    final uri = Uri.parse('tel:$digits');
    final ok = await launchUrl(uri);
    if (!ok && mounted) showToast(context, 'Could not open dialer.', isError: true);
  }

  Future<void> _openPhoto(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final grievance = state.grievances.where((g) => g.id == widget.grievanceId).firstOrNull;
    if (grievance == null) {
      return const AppDialogShell(
        title: 'Complaint not found',
        icon: Icons.error_outline_rounded,
        iconColor: AppColors.rose,
        child: Text('This grievance is no longer available.'),
      );
    }
    final asset = state.linkedAsset(grievance);

    return AppDialogShell(
      title: 'Photo verification & triage',
      subtitle: '${grievance.ticketCode} · ${Formatters.dateTime(grievance.createdAt)}',
      icon: Icons.fact_check_rounded,
      iconColor: AppColors.indigo,
      maxWidth: 860,
      headerTrailing: GrievanceStatusBadge(grievance.status),
      footer: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.end,
        children: [
          if (grievance.contactNumber.trim().isNotEmpty)
            OutlinedButton.icon(
              onPressed: () => _call(grievance.contactNumber),
              icon: const Icon(Icons.call_rounded, size: 15),
              label: const Text('Call citizen'),
            ),
          OutlinedButton.icon(
            onPressed: _updating || grievance.status == GrievanceStatus.pending
                ? null
                : () => _setStatus(grievance, GrievanceStatus.pending),
            icon: const Icon(Icons.schedule_rounded, size: 15),
            label: const Text('Pending'),
          ),
          OutlinedButton.icon(
            onPressed: _updating || grievance.status == GrievanceStatus.inProgress
                ? null
                : () => _setStatus(grievance, GrievanceStatus.inProgress),
            icon: const Icon(Icons.engineering_rounded, size: 15),
            label: const Text('In progress'),
          ),
          FilledButton.icon(
            onPressed: _updating || grievance.status == GrievanceStatus.resolved
                ? null
                : () => _setStatus(grievance, GrievanceStatus.resolved),
            icon: _updating
                ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.verified_rounded, size: 15),
            label: const Text('Mark resolved'),
          ),
        ],
      ),
      child: AdaptiveSplit(
        breakpoint: 760,
        firstFlex: 3,
        secondFlex: 2,
        spacing: 16,
        first: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 300,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.canvasDeep,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: grievance.hasPhoto
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(
                          grievance.photoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const _PhotoPlaceholder(message: 'Photo could not be loaded.'),
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return const Center(child: CircularProgressIndicator(strokeWidth: 2));
                          },
                        ),
                        Positioned(
                          right: 10,
                          bottom: 10,
                          child: FilledButton.icon(
                            onPressed: () => _openPhoto(grievance.photoUrl!),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.black.withValues(alpha: 0.55),
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 34),
                            ),
                            icon: const Icon(Icons.open_in_new_rounded, size: 14),
                            label: const Text('Open photo', style: TextStyle(fontSize: 10.5)),
                          ),
                        ),
                      ],
                    )
                  : const _PhotoPlaceholder(message: 'No photo evidence attached by citizen.'),
            ),
            const SizedBox(height: 14),
            const Text(
              'Citizen description',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.inkSecondary),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                grievance.description,
                style: const TextStyle(fontSize: 12, height: 1.6, color: AppColors.ink),
              ),
            ),
          ],
        ),
        second: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _InspectorCard(
              title: 'Ticket details',
              icon: Icons.confirmation_number_outlined,
              children: [
                _InspectorRow(label: 'Ticket ID', value: grievance.ticketCode, bold: true),
                _InspectorRow(label: 'Reported', value: Formatters.dateTime(grievance.createdAt)),
                _InspectorRow(label: 'Age', value: '${grievance.ageDays} days', valueColor: grievance.isOverdue ? AppColors.rose : null),
                _InspectorRow(label: 'SLA', value: grievance.isOverdue ? 'Breached' : 'Within window', valueColor: grievance.isOverdue ? AppColors.rose : AppColors.emerald, bold: true),
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: [UrgencyBadge(grievance.urgencyScore), GrievanceStatusBadge(grievance.status)]),
              ],
            ),
            const SizedBox(height: 12),
            _InspectorCard(
              title: 'Citizen',
              icon: Icons.person_outline_rounded,
              children: [
                _InspectorRow(label: 'Name', value: grievance.citizenName, bold: true),
                _InspectorRow(label: 'Contact', value: grievance.contactNumber.isEmpty ? 'Not provided' : grievance.contactNumber),
                _InspectorRow(label: 'Photo', value: grievance.hasPhoto ? 'Attached' : 'Not attached', valueColor: grievance.hasPhoto ? AppColors.emerald : AppColors.inkMuted),
              ],
            ),
            const SizedBox(height: 12),
            _InspectorCard(
              title: 'Linked asset',
              icon: Icons.location_on_outlined,
              children: [
                _InspectorRow(label: 'Asset', value: asset?.name ?? 'Unlinked / auto-detect pending', bold: asset != null),
                _InspectorRow(label: 'Category', value: asset?.category.label ?? '—'),
                _InspectorRow(label: 'Ward', value: asset == null ? '—' : 'Ward ${asset.wardNumber}'),
                _InspectorRow(label: 'Condition', value: asset?.condition.label ?? '—', valueColor: asset?.condition.color),
                if (asset != null) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      state.focusAsset(asset, switchToMap: true);
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.my_location_rounded, size: 14),
                    label: const Text('Locate on map', style: TextStyle(fontSize: 11)),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(15), border: Border.all(color: AppColors.border)),
              child: const Icon(Icons.photo_camera_outlined, color: AppColors.inkMuted, size: 24),
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted, height: 1.45)),
          ],
        ),
      ),
    );
  }
}

class _InspectorCard extends StatelessWidget {
  const _InspectorCard({required this.title, required this.icon, required this.children});

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: AppColors.indigo),
              const SizedBox(width: 6),
              Text(title, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.ink)),
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _InspectorRow extends StatelessWidget {
  const _InspectorRow({required this.label, required this.value, this.valueColor, this.bold = false});

  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.inkMuted)),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                color: valueColor ?? AppColors.ink,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
