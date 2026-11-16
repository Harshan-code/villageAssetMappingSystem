import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/audit_log_model.dart';
import '../../models/enums.dart';
import '../../providers/app_state_provider.dart';
import '../common/app_logo.dart';
import '../common/dialogs.dart';
import '../common/language_menu.dart';
import '../common/metrics.dart';

/// Desktop top navigation for the admin command center.
class AdminTopNav extends StatelessWidget {
  const AdminTopNav({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final locale = context.watch<LocaleProvider>();
    final showBrandText = MediaQuery.sizeOf(context).width >= 980;

    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: () => state.setTab(AdminTab.map),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: AppLogo(
                size: 32,
                showText: showBrandText,
                subtitle: showBrandText ? 'COMMAND CENTER' : null,
                textSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Container(width: 1, height: 26, color: AppColors.border),
          const SizedBox(width: 14),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: AdminTab.values.map((tab) {
                  final active = state.activeTab == tab;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _NavTab(
                      tab: tab,
                      active: active,
                      label: _tabLabel(locale, tab),
                      badge: _tabBadge(state, tab),
                      onTap: () => state.setTab(tab),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(width: 10),
          const LanguageMenu(compact: true),
          const SizedBox(width: 10),
          _ProfileMenu(state: state, locale: locale, compact: false),
        ],
      ),
    );
  }
}

/// Minimal app bar shown below the 768px breakpoint.
class AdminMobileAppBar extends StatelessWidget {
  const AdminMobileAppBar({
    super.key,
    required this.onControls,
  });

  final VoidCallback onControls;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final locale = context.watch<LocaleProvider>();

    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          const AppLogo(size: 30, showText: false),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Village Asset Map',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                    height: 1.15,
                  ),
                ),
                Text(
                  _tabLabel(locale, state.activeTab),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Open controls',
            onPressed: onControls,
            visualDensity: VisualDensity.compact,
            icon: Badge(
              isLabelVisible: state.activeAssetFilterCount > 0,
              label: Text('${state.activeAssetFilterCount}'),
              child: const Icon(Icons.tune_rounded, size: 20),
            ),
          ),
          const LanguageMenu(compact: true),
          const SizedBox(width: 2),
          _ProfileMenu(state: state, locale: locale, compact: true),
        ],
      ),
    );
  }
}

/// Bottom navigation shown below the 768px breakpoint.
class AdminBottomNav extends StatelessWidget {
  const AdminBottomNav({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final locale = context.watch<LocaleProvider>();

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: NavigationBar(
          height: 64,
          selectedIndex: state.activeTab.index,
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.indigoSoft,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: (index) => state.setTab(AdminTab.values[index]),
          destinations: AdminTab.values.map((tab) {
            final badge = _tabBadge(state, tab);
            return NavigationDestination(
              icon: _BottomIcon(icon: tab.icon, badge: badge),
              selectedIcon: _BottomIcon(
                icon: tab.icon,
                badge: badge,
                selected: true,
              ),
              label: _tabLabel(locale, tab),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _BottomIcon extends StatelessWidget {
  const _BottomIcon({required this.icon, this.badge, this.selected = false});

  final IconData icon;
  final String? badge;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final child = Icon(icon, size: 21);
    if (badge == null) return child;
    return Badge(
      label: Text(badge!),
      backgroundColor: AppColors.rose,
      child: child,
    );
  }
}

String _tabLabel(LocaleProvider locale, AdminTab tab) {
  return switch (tab) {
    AdminTab.map => locale.t('navMap'),
    AdminTab.analysis => locale.t('navAnalysis'),
    AdminTab.inventory => locale.t('navInventory'),
    AdminTab.grievances => locale.t('navGrievances'),
  };
}

String? _tabBadge(AppState state, AdminTab tab) {
  return switch (tab) {
    AdminTab.grievances when state.openGrievanceCount > 0 =>
      '${state.openGrievanceCount}',
    AdminTab.inventory when state.lowStockCount > 0 => '${state.lowStockCount}',
    _ => null,
  };
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.tab,
    required this.active,
    required this.label,
    required this.onTap,
    this.badge,
  });

  final AdminTab tab;
  final bool active;
  final String label;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? AppColors.indigoSoft : Colors.transparent,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: active
                  ? AppColors.indigo.withValues(alpha: 0.2)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                tab.icon,
                size: 16,
                color: active ? AppColors.indigo : AppColors.inkMuted,
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                  color: active ? AppColors.indigoDeep : AppColors.inkSecondary,
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: active ? AppColors.indigo : AppColors.roseSoft,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    badge!,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: active ? Colors.white : AppColors.rose,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileMenu extends StatelessWidget {
  const _ProfileMenu({
    required this.state,
    required this.locale,
    required this.compact,
  });

  final AppState state;
  final LocaleProvider locale;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final profile = state.adminProfile;

    return PopupMenuButton<String>(
      offset: const Offset(0, 48),
      tooltip: 'Account',
      color: AppColors.surface,
      elevation: 12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: const BorderSide(color: AppColors.border),
      ),
      onSelected: (value) async {
        switch (value) {
          case 'audit':
            await showDialog<void>(
              context: context,
              builder: (_) => AuditTrailDialog(logs: state.auditLogs),
            );
          case 'logout':
            state.signOut();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          enabled: false,
          height: 68,
          child: Row(
            children: [
              InitialsAvatar(initials: profile.initials, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      profile.name,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      profile.role,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, color: AppColors.inkMuted),
                    ),
                    Text(
                      profile.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 9.5, color: AppColors.inkFaint),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          value: 'audit',
          child: Row(
            children: [
              Icon(Icons.history_rounded, size: 16, color: AppColors.inkSecondary),
              SizedBox(width: 9),
              Text('Audit trail'),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout_rounded, size: 16, color: AppColors.rose),
              SizedBox(width: 9),
              Text('Logout', style: TextStyle(color: AppColors.rose)),
            ],
          ),
        ),
      ],
      child: Row(
        children: [
          InitialsAvatar(initials: profile.initials, size: compact ? 30 : 34),
          if (!compact) ...[
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  profile.name,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  profile.role,
                  style: const TextStyle(fontSize: 9, color: AppColors.inkMuted),
                ),
              ],
            ),
            const SizedBox(width: 4),
            const Icon(Icons.expand_more_rounded, size: 16, color: AppColors.inkMuted),
          ],
        ],
      ),
    );
  }
}

class AuditTrailDialog extends StatelessWidget {
  const AuditTrailDialog({super.key, required this.logs});

  final List<AuditLog> logs;

  @override
  Widget build(BuildContext context) {
    return AppDialogShell(
      title: 'Administrative audit trail',
      subtitle: 'Immutable record of registry and grievance actions.',
      icon: Icons.history_rounded,
      iconColor: AppColors.indigo,
      maxWidth: 520,
      child: logs.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'No audit entries yet.',
                  style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
                ),
              ),
            )
          : Column(
              children: logs.map((log) {
                final action = log.actionType;
                final timestamp = log.timestamp;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 3),
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: AppColors.indigo,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              action,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.ink,
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              Formatters.relative(timestamp),
                              style: const TextStyle(
                                fontSize: 10,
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
    );
  }
}
