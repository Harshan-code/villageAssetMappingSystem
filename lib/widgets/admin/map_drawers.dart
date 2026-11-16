import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/location_service.dart';
import '../../data/demo_data.dart';
import '../../models/asset_model.dart';
import '../../models/enums.dart';
import '../../providers/app_state_provider.dart';
import '../common/badges.dart';
import '../common/controls.dart';
import '../common/dialogs.dart';
import '../common/section_header.dart';

/// Floating white card that hosts every geospatial tool.
class MapDrawerShell extends StatelessWidget {
  const MapDrawerShell({
    super.key,
    required this.title,
    required this.icon,
    required this.onClose,
    required this.child,
    this.subtitle,
    this.width = 344,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback onClose;
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Never exceed the space available, which keeps drawers usable inside
        // the mobile bottom sheet as well as on the desktop map overlay.
        final resolvedWidth =
            constraints.hasBoundedWidth && constraints.maxWidth < width
                ? constraints.maxWidth
                : width;
        return Container(
          width: resolvedWidth,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: AppColors.floatingShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 13, 9, 11),
                child: Row(
                  children: [
                    IconTile(icon: icon, color: AppColors.indigo, size: 32, iconSize: 16),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 1),
                            Text(
                              subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close tool',
                      onPressed: onClose,
                      icon: const Icon(Icons.close_rounded, size: 17),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(15, 14, 15, 18),
                  child: child,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Routes the active toolbar tool to its drawer content.
class MapDrawer extends StatelessWidget {
  const MapDrawer({super.key, required this.tool, required this.onClose});

  final MapTool tool;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return switch (tool) {
      MapTool.settings => MapSettingsPanel(onClose: onClose),
      MapTool.layers => MapLayersPanel(onClose: onClose),
      MapTool.categories => MapCategoryPanel(onClose: onClose),
      MapTool.editAsset => EditAssetPanel(onClose: onClose),
      MapTool.addAsset => AddAssetPanel(onClose: onClose),
      MapTool.measure => MeasurePanel(onClose: onClose),
      MapTool.search => MapSearchPanel(onClose: onClose),
    };
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Settings
// ─────────────────────────────────────────────────────────────────────────────
class MapSettingsPanel extends StatelessWidget {
  const MapSettingsPanel({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return MapDrawerShell(
      title: 'Map settings',
      subtitle: 'Base imagery, overlays and behaviour',
      icon: Icons.tune_rounded,
      onClose: onClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _MiniLabel('BASE MAP STYLE'),
          const SizedBox(height: 8),
          ...MapBaseLayer.values.map(
            (layer) => _LayerOption(
              layer: layer,
              selected: state.baseLayer == layer,
              onTap: () => state.setBaseLayer(layer),
            ),
          ),
          const SizedBox(height: 6),
          const LabeledDivider(),
          ToggleField(
            title: 'Show asset markers',
            subtitle: 'Pin every mapped infrastructure asset',
            icon: Icons.location_on_rounded,
            value: state.showMarkers,
            onChanged: (_) => state.toggleMarkers(),
          ),
          const SizedBox(height: 6),
          LabeledSlider(
            label: 'Coverage radius',
            value: state.coverageRadiusMeters,
            min: 100,
            max: 1200,
            divisions: 22,
            suffix: ' m',
            onChanged: state.setCoverageRadius,
          ),
          const SizedBox(height: 2),
          LabeledSlider(
            label: 'Heatmap intensity',
            value: state.heatIntensity,
            min: 0.2,
            max: 2,
            divisions: 18,
            valueLabel: '${state.heatIntensity.toStringAsFixed(1)}×',
            onChanged: state.setHeatIntensity,
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              state.requestMapFit();
              showToast(context, 'Camera fitted to all mapped assets.');
            },
            icon: const Icon(Icons.fit_screen_rounded, size: 16),
            label: const Text('Fit all assets in view'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () {
              state.setBaseLayer(MapBaseLayer.standard);
              state.setCoverageRadius(350);
              state.setHeatIntensity(1);
              state.requestMapFit();
              showToast(context, 'Map display reset to defaults.');
            },
            icon: const Icon(Icons.restart_alt_rounded, size: 16),
            label: const Text('Reset map display'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Layers
// ─────────────────────────────────────────────────────────────────────────────
class MapLayersPanel extends StatelessWidget {
  const MapLayersPanel({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return MapDrawerShell(
      title: 'Map layers',
      subtitle: 'Switch imagery and analytical overlays',
      icon: Icons.layers_rounded,
      onClose: onClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...MapBaseLayer.values.map(
            (layer) => _LayerOption(
              layer: layer,
              selected: state.baseLayer == layer,
              onTap: () => state.setBaseLayer(layer),
            ),
          ),
          const SizedBox(height: 6),
          const LabeledDivider(label: 'OVERLAYS'),
          ToggleField(
            title: 'Asset markers',
            subtitle: '${state.visibleAssets.length} assets in current filter',
            icon: Icons.place_rounded,
            value: state.showMarkers,
            onChanged: (_) => state.toggleMarkers(),
          ),
          const SizedBox(height: 12),
          const _MiniLabel('CATEGORY LEGEND'),
          const SizedBox(height: 8),
          ...AssetCategory.values.map((category) {
            final count = state.assets
                .where((asset) => asset.category == category)
                .length;
            return Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: category.tint,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(category.icon, size: 12, color: category.color),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      category.label,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ),
                  Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 4),
          const LabeledDivider(label: 'CONDITION'),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: AssetCondition.values
                .map((condition) => ConditionBadge(condition, dense: true))
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _LayerOption extends StatelessWidget {
  const _LayerOption({
    required this.layer,
    required this.selected,
    required this.onTap,
  });

  final MapBaseLayer layer;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Material(
        color: selected ? AppColors.indigoMist : AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected
                    ? AppColors.indigo.withValues(alpha: 0.4)
                    : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                IconTile(
                  icon: layer.icon,
                  color: selected ? AppColors.indigo : AppColors.inkMuted,
                  tint: selected ? AppColors.indigoSoft : AppColors.canvasDeep,
                  size: 30,
                  iconSize: 15,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        layer.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: selected ? AppColors.indigoDeep : AppColors.ink,
                        ),
                      ),
                      Text(
                        layer.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 9.5,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                  size: 17,
                  color: selected ? AppColors.indigo : AppColors.inkFaint,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Category filter
// ─────────────────────────────────────────────────────────────────────────────
class MapCategoryPanel extends StatelessWidget {
  const MapCategoryPanel({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return MapDrawerShell(
      title: 'Category filter',
      subtitle: '${state.visibleAssets.length} of ${state.assets.length} assets shown',
      icon: Icons.filter_alt_rounded,
      onClose: onClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Asset categories',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              TextButton(
                onPressed: state.clearAssetFilters,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Clear all', style: TextStyle(fontSize: 10.5)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ...AssetCategory.values.map((category) {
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
          }),
          const LabeledDivider(label: 'CONDITION'),
          ...AssetCondition.values.map((condition) {
            final count =
                state.assets.where((asset) => asset.condition == condition).length;
            return SelectableRow(
              label: condition.label,
              selected: state.conditionFilter.contains(condition),
              icon: switch (condition) {
                AssetCondition.operational => Icons.check_circle_rounded,
                AssetCondition.needsRepair => Icons.build_circle_rounded,
                AssetCondition.criticalFailure => Icons.error_rounded,
              },
              color: condition.color,
              tint: condition.tint,
              count: count,
              onTap: () => state.toggleCondition(condition),
              dense: true,
            );
          }),
          const LabeledDivider(label: 'WARD'),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: state.wardNumbers.map((ward) {
              final selected = state.wardFilter.contains(ward);
              return Material(
                color: selected ? AppColors.indigo : AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  onTap: () => state.toggleWard(ward),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: selected ? AppColors.indigo : AppColors.border,
                      ),
                    ),
                    child: Text(
                      'Ward $ward',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : AppColors.inkSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onClose,
            icon: const Icon(Icons.check_rounded, size: 16),
            label: Text('Show ${state.visibleAssets.length} assets'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Add asset
// ─────────────────────────────────────────────────────────────────────────────
class AddAssetPanel extends StatefulWidget {
  const AddAssetPanel({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  State<AddAssetPanel> createState() => _AddAssetPanelState();
}

class _AddAssetPanelState extends State<AddAssetPanel> {
  final _name = TextEditingController();
  final _ward = TextEditingController(text: '1');
  final _population = TextEditingController(text: '500');
  AssetCategory _category = AssetCategory.water;
  AssetCondition _condition = AssetCondition.operational;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoLocate(silent: true));
  }

  @override
  void dispose() {
    _name.dispose();
    _ward.dispose();
    _population.dispose();
    super.dispose();
  }

  Future<void> _autoLocate({bool silent = false}) async {
    final state = context.read<AppState>();
    if (state.pickedLocation != null) return;
    setState(() => _locating = true);
    final result = await LocationService.currentPosition();
    if (!mounted) return;
    context.read<AppState>().setPickedLocation(result.position);
    setState(() => _locating = false);
    if (!silent && result.message != null) {
      showToast(context, result.message!, icon: Icons.my_location_rounded);
    }
  }

  Future<void> _save() async {
    final state = context.read<AppState>();
    if (_name.text.trim().isEmpty) {
      showToast(context, 'Give the asset a recognisable name.', isError: true);
      return;
    }
    final position = state.pickedLocation ?? DemoData.villageCenter;
    final asset = Asset(
      id: '',
      name: _name.text.trim(),
      category: _category,
      condition: _condition,
      latitude: position.latitude,
      longitude: position.longitude,
      wardNumber: (int.tryParse(_ward.text) ?? 1).clamp(1, 99),
      populationServed: (int.tryParse(_population.text) ?? 0).clamp(0, 1000000),
      createdAt: DateTime.now(),
    );
    final ok = await state.saveAsset(asset, isNew: true);
    if (!mounted) return;
    if (ok) {
      showToast(context, '${asset.name} added to the village registry.');
      widget.onClose();
    } else {
      showToast(
        context,
        state.error ?? 'Could not save the asset. Please retry.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final position = state.pickedLocation ?? DemoData.villageCenter;
    return MapDrawerShell(
      title: 'Add village asset',
      subtitle: 'Pin it on the map, then describe it',
      icon: Icons.add_location_alt_rounded,
      onClose: widget.onClose,
      width: 370,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CoordinateBox(
            position: position,
            label: state.pickedLocation == null
                ? 'Village centre · tap map to reposition'
                : 'Pin captured · tap map to reposition',
            onUseGps: _locating ? null : () => _autoLocate(),
            locating: _locating,
            onUseCentre: () {
              state.setPickedLocation(DemoData.villageCenter);
              showToast(context, 'Pin moved to the village centre.');
            },
          ),
          const SizedBox(height: 15),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Asset name',
              hintText: 'e.g. Ward 4 Borewell',
              prefixIcon: Icon(Icons.badge_outlined, size: 18),
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<AssetCategory>(
            initialValue: _category,
            decoration: const InputDecoration(
              labelText: 'Category',
              prefixIcon: Icon(Icons.category_outlined, size: 18),
            ),
            items: AssetCategory.values
                .map(
                  (category) => DropdownMenuItem<AssetCategory>(
                    value: category,
                    child: Row(
                      children: [
                        Icon(category.icon, size: 15, color: category.color),
                        const SizedBox(width: 7),
                        Text(category.label, style: const TextStyle(fontSize: 12.5)),
                      ],
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _category = value);
            },
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<AssetCondition>(
            initialValue: _condition,
            decoration: const InputDecoration(
              labelText: 'Condition',
              prefixIcon: Icon(Icons.health_and_safety_outlined, size: 18),
            ),
            items: AssetCondition.values
                .map(
                  (condition) => DropdownMenuItem<AssetCondition>(
                    value: condition,
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: condition.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(condition.label, style: const TextStyle(fontSize: 12.5)),
                      ],
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _condition = value);
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ward,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Ward no.'),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: TextField(
                  controller: _population,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'People served'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          FilledButton.icon(
            onPressed: state.busy ? null : _save,
            icon: state.busy
                ? const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.add_location_alt_rounded, size: 17),
            label: Text(state.busy ? 'Saving…' : 'Save asset to registry'),
          ),
          const SizedBox(height: 8),
          const Text(
            'The GPS pin is captured automatically from this browser. You can fine-tune it by tapping anywhere on the map.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 9.5, height: 1.45, color: AppColors.inkMuted),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Edit asset
// ─────────────────────────────────────────────────────────────────────────────
class EditAssetPanel extends StatelessWidget {
  const EditAssetPanel({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final asset = state.selectedAsset;
    if (asset == null) {
      return MapDrawerShell(
        title: 'Edit asset',
        subtitle: 'Select an asset to update its record',
        icon: Icons.edit_location_alt_rounded,
        onClose: onClose,
        width: 370,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSearchField(
              hint: 'Search the registry…',
              onChanged: state.setAssetSearch,
              dense: true,
            ),
            const SizedBox(height: 10),
            if (state.visibleAssets.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 26),
                child: Center(
                  child: Text(
                    'No assets match this filter.',
                    style: TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
                  ),
                ),
              )
            else
              ...state.visibleAssets.take(14).map(
                    (entry) => SelectableRow(
                      label: entry.name,
                      meta: 'Ward ${entry.wardNumber} · ${entry.condition.label}',
                      icon: entry.category.icon,
                      color: entry.category.color,
                      tint: entry.category.tint,
                      selected: state.selectedAsset?.id == entry.id,
                      onTap: () => state.selectAsset(entry),
                      dense: true,
                    ),
                  ),
          ],
        ),
      );
    }

    return MapDrawerShell(
      title: 'Edit asset',
      subtitle: 'Ward ${asset.wardNumber} · ${asset.category.label}',
      icon: Icons.edit_location_alt_rounded,
      onClose: onClose,
      width: 370,
      child: _EditAssetForm(
        key: ValueKey(asset.id),
        asset: asset,
        onClose: onClose,
      ),
    );
  }
}

class _EditAssetForm extends StatefulWidget {
  const _EditAssetForm({super.key, required this.asset, required this.onClose});

  final Asset asset;
  final VoidCallback onClose;

  @override
  State<_EditAssetForm> createState() => _EditAssetFormState();
}

class _EditAssetFormState extends State<_EditAssetForm> {
  late final TextEditingController _name =
      TextEditingController(text: widget.asset.name);
  late final TextEditingController _ward =
      TextEditingController(text: '${widget.asset.wardNumber}');
  late final TextEditingController _population =
      TextEditingController(text: '${widget.asset.populationServed}');
  late AssetCategory _category = widget.asset.category;
  late AssetCondition _condition = widget.asset.condition;
  bool _locating = false;

  @override
  void dispose() {
    _name.dispose();
    _ward.dispose();
    _population.dispose();
    super.dispose();
  }

  Future<void> _useGps() async {
    setState(() => _locating = true);
    final result = await LocationService.currentPosition();
    if (!mounted) return;
    context.read<AppState>().setPickedLocation(result.position);
    setState(() => _locating = false);
    if (result.message != null) {
      showToast(context, result.message!, icon: Icons.my_location_rounded);
    }
  }

  Future<void> _save() async {
    final state = context.read<AppState>();
    if (_name.text.trim().isEmpty) {
      showToast(context, 'Asset name cannot be empty.', isError: true);
      return;
    }
    final position = state.pickedLocation ?? widget.asset.position;
    final updated = widget.asset.copyWith(
      name: _name.text.trim(),
      category: _category,
      condition: _condition,
      latitude: position.latitude,
      longitude: position.longitude,
      wardNumber: (int.tryParse(_ward.text) ?? widget.asset.wardNumber).clamp(1, 99),
      populationServed:
          (int.tryParse(_population.text) ?? widget.asset.populationServed)
              .clamp(0, 1000000),
    );
    final ok = await state.saveAsset(updated);
    if (!mounted) return;
    if (ok) {
      showToast(context, '${updated.name} updated.');
      widget.onClose();
    } else {
      showToast(
        context,
        state.error ?? 'Could not update the asset.',
        isError: true,
      );
    }
  }

  Future<void> _delete() async {
    final state = context.read<AppState>();
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this asset?',
      message:
          '“${widget.asset.name}” will be removed from the registry. Linked complaints will remain but become unassigned.',
      confirmLabel: 'Delete asset',
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed) return;
    final ok = await state.deleteAsset(widget.asset.id);
    if (!mounted) return;
    if (ok) {
      showToast(context, 'Asset removed from the registry.');
      widget.onClose();
    } else {
      showToast(
        context,
        state.error ?? 'Could not delete the asset.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final position = state.pickedLocation ?? widget.asset.position;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CoordinateBox(
          position: position,
          label: state.pickedLocation == null
              ? 'Stored location · tap map to move'
              : 'New pin captured · tap map to adjust',
          onUseGps: _locating ? null : _useGps,
          locating: _locating,
          onUseCentre: () {
            state.setPickedLocation(widget.asset.position);
            showToast(context, 'Pin restored to the stored location.');
          },
          centreLabel: 'Stored',
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Asset name'),
        ),
        const SizedBox(height: 9),
        DropdownButtonFormField<AssetCategory>(
          initialValue: _category,
          decoration: const InputDecoration(labelText: 'Category'),
          items: AssetCategory.values
              .map(
                (category) => DropdownMenuItem<AssetCategory>(
                  value: category,
                  child: Text(category.label, style: const TextStyle(fontSize: 12.5)),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _category = value);
          },
        ),
        const SizedBox(height: 9),
        DropdownButtonFormField<AssetCondition>(
          initialValue: _condition,
          decoration: const InputDecoration(labelText: 'Condition'),
          items: AssetCondition.values
              .map(
                (condition) => DropdownMenuItem<AssetCondition>(
                  value: condition,
                  child: Text(condition.label, style: const TextStyle(fontSize: 12.5)),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _condition = value);
          },
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _ward,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Ward no.'),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: TextField(
                controller: _population,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'People served'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: state.busy ? null : _save,
          icon: state.busy
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.save_rounded, size: 17),
          label: Text(state.busy ? 'Updating…' : 'Update asset record'),
        ),
        const SizedBox(height: 7),
        OutlinedButton.icon(
          onPressed: state.busy ? null : _delete,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.rose,
            side: BorderSide(color: AppColors.rose.withValues(alpha: 0.3)),
          ),
          icon: const Icon(Icons.delete_outline_rounded, size: 16),
          label: const Text('Delete asset'),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Measurement
// ─────────────────────────────────────────────────────────────────────────────
class MeasurePanel extends StatelessWidget {
  const MeasurePanel({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final points = state.measurePoints;
    final distance = points.length >= 2
        ? LocationService.distanceInMeters(points[0], points[1])
        : 0.0;
    final areaHectares =
        3.141592653589793 * state.measureRadiusMeters * state.measureRadiusMeters / 10000;

    return MapDrawerShell(
      title: 'Spatial measurement',
      subtitle: 'Distance ruler and service radius',
      icon: Icons.straighten_rounded,
      onClose: onClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: AppColors.indigoMist,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: AppColors.indigoSoft),
            ),
            child: Column(
              children: [
                Text(
                  distance > 0 ? Formatters.distance(distance) : 'Tap two points',
                  style: TextStyle(
                    fontSize: distance > 0 ? 28 : 17,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                    color: AppColors.indigoDeep,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  distance > 0 ? 'Straight-line distance' : 'on the map to measure',
                  style: const TextStyle(fontSize: 10.5, color: AppColors.inkMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _MeasurePoint(
            label: 'Point A',
            position: points.isNotEmpty ? points[0] : null,
            color: AppColors.emerald,
          ),
          const SizedBox(height: 6),
          _MeasurePoint(
            label: 'Point B',
            position: points.length >= 2 ? points[1] : null,
            color: AppColors.indigo,
          ),
          const SizedBox(height: 14),
          const _MiniLabel('SERVICE RADIUS'),
          LabeledSlider(
            label: 'Radius circle',
            value: state.measureRadiusMeters,
            min: 100,
            max: 1500,
            divisions: 28,
            suffix: ' m',
            onChanged: state.setMeasureRadius,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.circle_outlined, size: 15, color: AppColors.emerald),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Coverage area',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ),
                Text(
                  '${areaHectares.toStringAsFixed(2)} ha',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.emerald,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: points.isEmpty ? null : state.undoMeasurePoint,
                  icon: const Icon(Icons.undo_rounded, size: 15),
                  label: const Text('Undo'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: points.isEmpty ? null : state.clearMeasurement,
                  icon: const Icon(Icons.clear_rounded, size: 15),
                  label: const Text('Clear'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Tap the map to drop Point A and Point B. A radius circle is drawn around Point A using the slider value.',
            style: TextStyle(fontSize: 9.5, height: 1.45, color: AppColors.inkMuted),
          ),
        ],
      ),
    );
  }
}

class _MeasurePoint extends StatelessWidget {
  const _MeasurePoint({
    required this.label,
    required this.position,
    required this.color,
  });

  final String label;
  final LatLng? position;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Text(
            label == 'Point A' ? 'A' : 'B',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.inkSecondary,
            ),
          ),
        ),
        Text(
          position == null
              ? 'Not placed'
              : Formatters.coordinates(
                  position!.latitude,
                  position!.longitude,
                ),
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: position == null ? AppColors.inkMuted : AppColors.ink,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Search
// ─────────────────────────────────────────────────────────────────────────────
class MapSearchPanel extends StatelessWidget {
  const MapSearchPanel({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final query = state.assetSearch.trim().toLowerCase();
    final results = state.assets.where((asset) {
      if (query.isEmpty) return true;
      return '${asset.name} ${asset.category.label} ward ${asset.wardNumber}'
          .toLowerCase()
          .contains(query);
    }).toList()
      ..sort((a, b) {
        if (a.condition != b.condition) {
          return a.condition.index.compareTo(b.condition.index);
        }
        return a.name.compareTo(b.name);
      });

    return MapDrawerShell(
      title: 'Search & quick jump',
      subtitle: 'Find any asset in the village registry',
      icon: Icons.search_rounded,
      onClose: onClose,
      width: 360,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSearchField(
            hint: 'Asset name, ward or category…',
            autofocus: true,
            onChanged: state.setAssetSearch,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const _MiniLabel('QUICK WARD'),
              const Spacer(),
              Text(
                '${results.length} results',
                style: const TextStyle(fontSize: 10, color: AppColors.inkMuted),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: state.wardNumbers.map((ward) {
              final selected = state.wardFilter.contains(ward);
              return ActionChip(
                label: Text('W$ward'),
                onPressed: () => state.toggleWard(ward),
                backgroundColor:
                    selected ? AppColors.indigo : AppColors.surface,
                labelStyle: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.inkSecondary,
                ),
                side: BorderSide(
                  color: selected ? AppColors.indigo : AppColors.border,
                ),
                visualDensity: VisualDensity.compact,
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          if (results.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 26),
              child: Center(
                child: Text(
                  'No assets match that search.',
                  style: TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
                ),
              ),
            )
          else
            ...results.take(16).map(
                  (asset) => SelectableRow(
                    label: asset.name,
                    meta:
                        'Ward ${asset.wardNumber} · ${Formatters.coordinates(asset.latitude, asset.longitude)}',
                    icon: asset.category.icon,
                    color: asset.category.color,
                    tint: asset.category.tint,
                    selected: state.selectedAsset?.id == asset.id,
                    onTap: () {
                      state.focusAsset(asset);
                      onClose();
                      showToast(context, 'Jumped to ${asset.name}.');
                    },
                    dense: true,
                  ),
                ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared bits
// ─────────────────────────────────────────────────────────────────────────────
class _CoordinateBox extends StatelessWidget {
  const _CoordinateBox({
    required this.position,
    required this.label,
    required this.onUseGps,
    required this.locating,
    required this.onUseCentre,
    this.centreLabel = 'Village centre',
  });

  final LatLng position;
  final String label;
  final VoidCallback? onUseGps;
  final bool locating;
  final VoidCallback onUseCentre;
  final String centreLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.indigoSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.my_location_rounded, size: 15, color: AppColors.indigo),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Formatters.coordinates(
                        position.latitude,
                        position.longitude,
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      label,
                      style: const TextStyle(fontSize: 9.5, color: AppColors.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onUseGps,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  icon: locating
                      ? const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.gps_fixed_rounded, size: 14),
                  label: Text(
                    locating ? 'Locating…' : 'Auto-grab GPS',
                    style: const TextStyle(fontSize: 10.5),
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onUseCentre,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  icon: const Icon(Icons.center_focus_strong_rounded, size: 14),
                  label: Text(
                    centreLabel,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10.5),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniLabel extends StatelessWidget {
  const _MiniLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 9,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.9,
        color: AppColors.inkMuted,
      ),
    );
  }
}
