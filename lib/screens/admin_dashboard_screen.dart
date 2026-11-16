import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../models/enums.dart';
import '../providers/app_state_provider.dart';
import '../widgets/admin/admin_top_nav.dart';
import '../widgets/admin/analysis_sidebar.dart';
import '../widgets/admin/grievances_sidebar.dart';
import '../widgets/admin/inventory_sidebar.dart';
import '../widgets/admin/map_sidebar.dart';
import '../widgets/admin/map_viewport.dart';
import '../widgets/common/dialogs.dart';
import 'tabs/analysis_tab.dart';
import 'tabs/grievances_tab.dart';
import 'tabs/inventory_tab.dart';

/// Below this width the shell switches to the mobile navigation pattern.
const double kMobileBreakpoint = 768;

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  String? _lastError;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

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

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < kMobileBreakpoint;
        final content = _buildContent(state);

        return Scaffold(
          backgroundColor: AppColors.canvas,
          body: Column(
            children: [
              if (isMobile)
                AdminMobileAppBar(
                  onControls: () => _openControlsSheet(context, state),
                )
              else
                const AdminTopNav(),
              Expanded(
                child: isMobile
                    ? Stack(
                        children: [
                          Positioned.fill(child: content),
                          if (state.busy) const _SyncingBadge(),
                        ],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildSidebar(context, state),
                          Expanded(
                            child: Stack(
                              children: [
                                Positioned.fill(child: content),
                                if (state.busy) const _SyncingBadge(),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
          bottomNavigationBar: isMobile ? const AdminBottomNav() : null,
        );
      },
    );
  }

  /// Full-height bottom sheet that replaces the contextual sidebar on phones.
  Future<void> _openControlsSheet(BuildContext context, AppState state) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final height = MediaQuery.sizeOf(sheetContext).height * 0.86;
        return Container(
          height: height,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              const _SheetGrabber(),
              Expanded(
                child: _buildSidebar(
                  context,
                  state,
                  onClose: () => Navigator.of(sheetContext).maybePop(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSidebar(
    BuildContext context,
    AppState state, {
    VoidCallback? onClose,
  }) {
    switch (state.activeTab) {
      case AdminTab.map:
        return MapSidebar(onBeforeAction: onClose);
      case AdminTab.analysis:
        return const AnalysisSidebar();
      case AdminTab.inventory:
        return InventorySidebar(
          onAddMaterial: () {
            onClose?.call();
            showInventoryItemDialog(context);
          },
          onImport: () {
            onClose?.call();
            showInventoryImportDialog(context);
          },
        );
      case AdminTab.grievances:
        return const GrievancesSidebar();
    }
  }

  Widget _buildContent(AppState state) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: KeyedSubtree(
        key: ValueKey(state.activeTab),
        child: switch (state.activeTab) {
          AdminTab.map => const MapViewport(),
          AdminTab.analysis => const AnalysisTab(),
          AdminTab.inventory => const InventoryTab(),
          AdminTab.grievances => const GrievancesTab(),
        },
      ),
    );
  }
}

class _SheetGrabber extends StatelessWidget {
  const _SheetGrabber();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: AppColors.borderStrong,
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}

class _SyncingBadge extends StatelessWidget {
  const _SyncingBadge();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 12,
      right: 16,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.border),
          boxShadow: AppColors.cardShadow,
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 8),
            Text(
              'Syncing…',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: AppColors.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
