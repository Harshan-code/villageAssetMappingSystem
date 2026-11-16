import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/localization/app_localizations.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../core/utils/location_service.dart';
import '../data/demo_data.dart';
import '../models/asset_model.dart';
import '../models/grievance_model.dart';
import '../providers/app_state_provider.dart';
import '../widgets/citizen/citizen_village_map.dart';
import '../widgets/citizen/report_issue_dialog.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/app_logo.dart';
import '../widgets/common/badges.dart';
import '../widgets/common/dialogs.dart';
import '../widgets/common/language_menu.dart';
import '../widgets/common/metrics.dart';
import '../widgets/common/section_header.dart';
import '../widgets/common/tab_layout.dart';

class CitizenPortalScreen extends StatefulWidget {
  const CitizenPortalScreen({super.key});

  @override
  State<CitizenPortalScreen> createState() => _CitizenPortalScreenState();
}

class _CitizenPortalScreenState extends State<CitizenPortalScreen> {
  String? _lastError;
  int _viewIndex = 0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final locale = context.watch<LocaleProvider>();
    final isMobile = MediaQuery.sizeOf(context).width < 768;

    if (state.error != null && state.error != _lastError) {
      _lastError = state.error;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || state.error == null) return;
        showToast(context, state.error!, isError: true);
        state.clearError();
      });
    } else if (state.error == null) {
      _lastError = null;
    }

    return Scaffold(
      backgroundColor: AppColors.canvas,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openReport(context),
        backgroundColor: AppColors.rose,
        foregroundColor: Colors.white,
        elevation: 4,
        icon: const Icon(Icons.campaign_rounded),
        label: Text(
          locale.t('reportIssueKn'),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
        ),
      ),
      bottomNavigationBar: isMobile
          ? NavigationBar(
              selectedIndex: _viewIndex,
              onDestinationSelected: (index) => setState(() => _viewIndex = index),
              backgroundColor: AppColors.surface,
              indicatorColor: AppColors.indigoSoft,
              height: 66,
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.map_outlined),
                  selectedIcon: const Icon(Icons.map_rounded),
                  label: locale.t('map'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.view_list_outlined),
                  selectedIcon: const Icon(Icons.view_list_rounded),
                  label: locale.t('details'),
                ),
              ],
            )
          : null,
      body: Column(
        children: [
          _CitizenHeader(onReport: () => _openReport(context)),
          if (!isMobile)
            _CitizenTabBar(
              selectedIndex: _viewIndex,
              onChanged: (index) => setState(() => _viewIndex = index),
              detailsLabel: locale.t('details'),
            ),
          Expanded(
            child: _viewIndex == 0
                ? _buildMapView(context, state, locale)
                : _buildDetailsView(context, state, locale),
          ),
        ],
      ),
    );
  }

  Widget _buildMapView(
    BuildContext context,
    AppState state,
    LocaleProvider locale,
  ) {
    final isMobile = MediaQuery.sizeOf(context).width < 768;
    final available = MediaQuery.sizeOf(context).height - 300;
    final mapHeight =
        isMobile ? available.clamp(320.0, 470.0).toDouble() : 470.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 90),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CitizenVillageMap(height: mapHeight),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.indigoSoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.indigo.withValues(alpha: 0.18)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.touch_app_rounded, size: 15, color: AppColors.indigo),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Tap any asset pin to see its condition and automatic repair-cost estimate.',
                        style: TextStyle(
                          fontSize: 10.5,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                          color: AppColors.indigoDeep,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AdaptiveGrid(
                children: [
                  KpiCard(
                    label: locale.t('assetsMapped'),
                    value: '${state.assets.length}',
                    icon: Icons.location_on_rounded,
                    accent: AppColors.indigo,
                    tint: AppColors.indigoSoft,
                    caption: locale.t('villageAtGlance'),
                  ),
                  KpiCard(
                    label: locale.t('openGrievances'),
                    value: '${state.openGrievanceCount}',
                    icon: Icons.notifications_active_rounded,
                    accent: AppColors.amber,
                    tint: AppColors.amberSoft,
                    caption: locale.t('trackComplaint'),
                  ),
                  KpiCard(
                    label: locale.t('resolvedRate'),
                    value: Formatters.percent(state.resolutionRate),
                    icon: Icons.verified_rounded,
                    accent: AppColors.emerald,
                    tint: AppColors.emeraldSoft,
                    caption: '${state.resolvedGrievanceCount} closed',
                  ),
                  KpiCard(
                    label: locale.t('wardsCovered'),
                    value: '${state.wardNumbers.length}',
                    icon: Icons.grid_view_rounded,
                    accent: AppColors.teal,
                    tint: AppColors.tealSoft,
                    caption: DemoData.gramPanchayat,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailsView(
    BuildContext context,
    AppState state,
    LocaleProvider locale,
  ) {
    final recent = [...state.grievances]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final recentView = recent.take(6).toList();
    final nearby = [...state.assets]
      ..sort((a, b) => b.populationServed.compareTo(a.populationServed));
    final nearbyView = nearby.take(8).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 90),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HeroCard(
                locale: locale,
                onReport: () => _openReport(context),
              ),
              const SizedBox(height: 16),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionHeader(
                      title: locale.t('nearbyAssets'),
                      subtitle: locale.t('viewMap'),
                      icon: Icons.holiday_village_rounded,
                      iconColor: AppColors.indigo,
                    ),
                    const SizedBox(height: 12),
                    if (nearbyView.isEmpty)
                      Text(locale.t('noResults'), style: const TextStyle(color: AppColors.inkMuted))
                    else
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: nearbyView.map((asset) {
                          return SizedBox(
                            width: 260,
                            child: _AssetTile(asset: asset, onNavigate: () => _navigateToAsset(asset)),
                          );
                        }).toList(),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppCard(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionHeader(
                      title: locale.t('recentReports'),
                      subtitle: locale.t('trackComplaint'),
                      icon: Icons.fact_check_rounded,
                      iconColor: AppColors.rose,
                    ),
                    const SizedBox(height: 10),
                    if (recentView.isEmpty)
                      Text(locale.t('noResults'), style: const TextStyle(color: AppColors.inkMuted))
                    else
                      for (final grievance in recentView)
                        _RecentGrievanceRow(
                          grievance: grievance,
                          assetName: state.linkedAsset(grievance)?.name,
                        ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openReport(BuildContext context) async {
    final submitted = await showReportIssueDialog(context);
    if (submitted != null && context.mounted) {
      showToast(context, '${context.read<LocaleProvider>().t('ticketId')}: ${submitted.ticketCode}');
    }
  }

  Future<void> _navigateToAsset(Asset asset) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${asset.latitude},${asset.longitude}',
    );
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      showToast(context, 'Could not open Google Maps.', isError: true);
    }
  }
}

class _CitizenTabBar extends StatelessWidget {
  const _CitizenTabBar({
    required this.selectedIndex,
    required this.onChanged,
    required this.detailsLabel,
  });

  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final String detailsLabel;

  @override
  Widget build(BuildContext context) {
    final mapLabel = context.watch<LocaleProvider>().t('map');
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Row(
            children: [
              _CitizenTabButton(
                icon: Icons.map_outlined,
                label: mapLabel,
                selected: selectedIndex == 0,
                onTap: () => onChanged(0),
              ),
              const SizedBox(width: 8),
              _CitizenTabButton(
                icon: Icons.view_list_outlined,
                label: detailsLabel,
                selected: selectedIndex == 1,
                onTap: () => onChanged(1),
              ),
              const Spacer(),
              const Text(
                'Tap a pin for its repair estimate',
                style: TextStyle(fontSize: 10, color: AppColors.inkMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CitizenTabButton extends StatelessWidget {
  const _CitizenTabButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.indigoSoft : Colors.transparent,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: selected ? AppColors.indigo.withValues(alpha: 0.2) : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected ? AppColors.indigo : AppColors.inkMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? AppColors.indigoDeep : AppColors.inkSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CitizenHeader extends StatelessWidget {
  const _CitizenHeader({required this.onReport});

  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final locale = context.watch<LocaleProvider>();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 768;
          return Row(
            children: [
              AppLogo(
                size: compact ? 30 : 34,
                subtitle: compact ? null : 'CITIZEN PORTAL',
                textSize: compact ? 14 : 16,
              ),
              const Spacer(),
              const LanguageMenu(compact: true),
              const SizedBox(width: 8),
              if (!compact) ...[
                OutlinedButton.icon(
                  onPressed: onReport,
                  icon: const Icon(Icons.campaign_rounded, size: 16),
                  label: Text(locale.t('quickReport'), style: const TextStyle(fontSize: 11.5)),
                ),
                const SizedBox(width: 8),
              ],
              PopupMenuButton<String>(
                tooltip: state.userName,
                onSelected: (v) {
                  if (v == 'logout') context.read<AppState>().signOut();
                },
                itemBuilder: (_) => [
                  PopupMenuItem(enabled: false, child: Text(state.userName)),
                  const PopupMenuDivider(),
                  PopupMenuItem(value: 'logout', child: Text(locale.t('logout'))),
                ],
                child: Row(
                  children: [
                    const InitialsAvatar(initials: 'CT', size: 32),
                    if (!compact) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.expand_more_rounded, size: 16, color: AppColors.inkMuted),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.locale, required this.onReport});

  final LocaleProvider locale;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;
    return Container(
      padding: EdgeInsets.all(compact ? 18 : 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.indigoDeep, AppColors.indigo, Color(0xFF0F766E)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.floatingShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            locale.t('heroTitle'),
            style: TextStyle(
              fontSize: compact ? 21 : 27,
              height: 1.2,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            locale.t('heroSubtitle'),
            style: TextStyle(
              fontSize: compact ? 12 : 13,
              height: 1.55,
              color: Colors.white.withValues(alpha: 0.86),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: onReport,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.indigoDeep,
                ),
                icon: const Icon(Icons.campaign_rounded, size: 18),
                label: Text(locale.t('reportIssueKn')),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final result = await LocationService.currentPosition();
                  if (!context.mounted) return;
                  showToast(
                    context,
                    result.message ??
                        'GPS: ${result.position.latitude.toStringAsFixed(4)}, ${result.position.longitude.toStringAsFixed(4)}',
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
                ),
                icon: const Icon(Icons.my_location_rounded, size: 16),
                label: Text(locale.t('detectLocation')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}


class _AssetTile extends StatelessWidget {
  const _AssetTile({required this.asset, required this.onNavigate});

  final Asset asset;
  final VoidCallback onNavigate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          IconTile(icon: asset.category.icon, color: asset.category.color, tint: asset.category.tint, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(asset.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Row(
                  children: [
                    ConditionBadge(asset.condition, dense: true),
                    const SizedBox(width: 6),
                    Text('Ward ${asset.wardNumber}', style: const TextStyle(fontSize: 9.5, color: AppColors.inkMuted)),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Navigate',
            onPressed: onNavigate,
            icon: const Icon(Icons.navigation_rounded, size: 17, color: AppColors.indigo),
          ),
        ],
      ),
    );
  }
}

class _RecentGrievanceRow extends StatelessWidget {
  const _RecentGrievanceRow({required this.grievance, required this.assetName});

  final Grievance grievance;
  final String? assetName;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(grievance.ticketCode, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 8),
                    GrievanceStatusBadge(grievance.status, dense: true),
                    const SizedBox(width: 6),
                    UrgencyBadge(grievance.urgencyScore, dense: true),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  grievance.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10.5, height: 1.4, color: AppColors.inkSecondary),
                ),
                const SizedBox(height: 4),
                Text(
                  '${assetName ?? 'Village asset'} · ${Formatters.relative(grievance.createdAt)}',
                  style: const TextStyle(fontSize: 9.5, color: AppColors.inkMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
