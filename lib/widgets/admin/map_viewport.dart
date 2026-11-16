import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/location_service.dart';
import '../../data/demo_data.dart';
import '../../models/analytics_models.dart';
import '../../models/asset_model.dart';
import '../../models/enums.dart';
import '../../providers/app_state_provider.dart';
import '../common/app_card.dart';
import '../common/badges.dart';
import '../common/dialogs.dart';
import 'map_drawers.dart';
import 'map_toolbar.dart';

class MapViewport extends StatefulWidget {
  const MapViewport({super.key});

  @override
  State<MapViewport> createState() => _MapViewportState();
}

class _MapViewportState extends State<MapViewport> {
  final MapController _mapController = MapController();
  bool _ready = false;
  int _lastFocusSerial = 0;
  int _lastFitSerial = 0;

  /// Tracks the tool currently hosted in a bottom sheet on phones.
  MapTool? _sheetTool;
  PersistentBottomSheetController? _sheetController;

  @override
  void dispose() {
    final controller = _sheetController;
    _sheetController = null;
    if (controller != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => controller.close());
    }
    _mapController.dispose();
    super.dispose();
  }

  /// On narrow screens geospatial tools dock into a persistent bottom sheet.
  /// Unlike a modal sheet this leaves the map interactive, so pin-dropping and
  /// distance measurement still work on phones.
  void _syncToolSheet(AppState state) {
    final tool = state.activeTool;
    if (_sheetTool == tool) return;
    _sheetTool = tool;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final previous = _sheetController;
      _sheetController = null;
      if (previous != null) previous.close();
      if (tool == null) return;

      final scaffold = Scaffold.maybeOf(context);
      if (scaffold == null) return;
      final controller = scaffold.showBottomSheet(
        (sheetContext) {
          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.72,
                ),
                child: MapDrawer(tool: tool, onClose: state.closeTool),
              ),
            ),
          );
        },
        backgroundColor: Colors.transparent,
        elevation: 0,
      );
      _sheetController = controller;
      controller.closed.whenComplete(() {
        if (_sheetController == controller) _sheetController = null;
        _sheetTool = null;
        if (mounted && state.activeTool == tool) state.closeTool();
      });
    });
  }

  void _syncCamera(AppState state) {
    if (!_ready) return;
    if (state.mapFocusSerial != _lastFocusSerial) {
      _lastFocusSerial = state.mapFocusSerial;
      final asset = state.mapFocusAsset;
      if (asset != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _mapController.move(asset.position, 17.2);
        });
      }
    }
    if (state.mapFitSerial != _lastFitSerial) {
      _lastFitSerial = state.mapFitSerial;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _fitAll(state);
      });
    }
  }

  void _fitAll(AppState state) {
    final points = state.visibleAssets.map((asset) => asset.position).toList();
    if (points.isEmpty) {
      _mapController.move(DemoData.villageCenter, 15);
      return;
    }
    if (points.length == 1) {
      _mapController.move(points.first, 17);
      return;
    }
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(points),
        padding: const EdgeInsets.only(left: 70, right: 70, top: 70, bottom: 70),
      ),
    );
  }

  Asset? _nearestAsset(AppState state, LatLng point) {
    Asset? nearest;
    var bestDistance = double.infinity;
    for (final asset in state.visibleAssets) {
      final distance = const Distance().as(LengthUnit.Meter, asset.position, point);
      if (distance < bestDistance) {
        bestDistance = distance;
        nearest = asset;
      }
    }
    return bestDistance <= 70 ? nearest : null;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    _syncCamera(state);

    final activeTool = state.activeTool;
    final points = state.visibleAssets.map((asset) => asset.position).toList();
    final bounds = points.isEmpty ? null : LatLngBounds.fromPoints(points);
    final tileUrl = state.baseLayer == MapBaseLayer.satellite
        ? 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
        : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 768;
        final drawerMaxHeight = constraints.maxHeight - 32;
        if (isMobile) _syncToolSheet(state);
        return Stack(
          children: [
            Positioned.fill(
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: DemoData.villageCenter,
                  initialZoom: 15,
                  minZoom: 12,
                  maxZoom: 19,
                  initialCameraFit: bounds == null
                      ? null
                      : CameraFit.bounds(
                          bounds: bounds,
                          padding: const EdgeInsets.only(
                            left: 70,
                            right: 70,
                            top: 70,
                            bottom: 70,
                          ),
                        ),
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                  onMapReady: () {
                    _ready = true;
                    if (state.visibleAssets.length > 1) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) _fitAll(state);
                      });
                    }
                  },
                  onTap: (_, point) {
                    if (state.activeTool == null) {
                      final nearest = _nearestAsset(state, point);
                      state.selectAsset(nearest);
                    } else {
                      state.onMapTap(point);
                    }
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate: tileUrl,
                    userAgentPackageName: 'in.villageassetmap.app',
                    maxZoom: 19,
                  ),
                  if (state.baseLayer == MapBaseLayer.heatmap)
                    CircleLayer(
                      circles: state.visibleAssets.map((asset) {
                        final intensity = state.heatIntensity.clamp(0.2, 2.0);
                        return CircleMarker(
                          point: asset.position,
                          radius: (55 + asset.populationServed / 9) * intensity,
                          useRadiusInMeter: true,
                          color: asset.condition.color.withValues(
                            alpha: (0.1 * intensity).clamp(0.04, 0.26),
                          ),
                          borderColor: asset.condition.color.withValues(alpha: 0.28),
                          borderStrokeWidth: 1,
                        );
                      }).toList(),
                    ),
                  if (state.baseLayer == MapBaseLayer.coverage)
                    CircleLayer(
                      circles: state.visibleAssets.map((asset) {
                        return CircleMarker(
                          point: asset.position,
                          radius: state.coverageRadiusMeters,
                          useRadiusInMeter: true,
                          color: asset.category.color.withValues(alpha: 0.08),
                          borderColor: asset.category.color.withValues(alpha: 0.32),
                          borderStrokeWidth: 1.2,
                        );
                      }).toList(),
                    ),
                  if (state.measurePoints.isNotEmpty)
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: state.measurePoints.first,
                          radius: state.measureRadiusMeters,
                          useRadiusInMeter: true,
                          color: AppColors.indigo.withValues(alpha: 0.07),
                          borderColor: AppColors.indigo.withValues(alpha: 0.5),
                          borderStrokeWidth: 1.6,
                        ),
                      ],
                    ),
                  if (state.measurePoints.length >= 2)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: state.measurePoints,
                          strokeWidth: 3,
                          color: AppColors.indigo,
                          borderColor: Colors.white,
                          borderStrokeWidth: 2,
                        ),
                      ],
                    ),
                  if (state.showMarkers)
                    MarkerLayer(
                      markers: state.visibleAssets.map((asset) {
                        return Marker(
                          point: asset.position,
                          width: 44,
                          height: 48,
                          child: _AssetPin(
                            asset: asset,
                            selected: state.selectedAsset?.id == asset.id,
                            onTap: () => state.selectAsset(asset),
                          ),
                        );
                      }).toList(),
                    ),
                  if (state.pickedLocation != null &&
                      (activeTool == MapTool.addAsset || activeTool == MapTool.editAsset))
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: state.pickedLocation!,
                          width: 46,
                          height: 50,
                          child: _PickedPin(
                            onTap: () => showToast(
                              context,
                              'Pin at ${Formatters.coordinates(state.pickedLocation!.latitude, state.pickedLocation!.longitude)}',
                              icon: Icons.my_location_rounded,
                            ),
                          ),
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      for (var index = 0; index < state.measurePoints.length; index++)
                        Marker(
                          point: state.measurePoints[index],
                          width: 30,
                          height: 30,
                          child: _MeasureMarker(
                            label: index == 0 ? 'A' : 'B',
                            color: index == 0 ? AppColors.emerald : AppColors.indigo,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              left: 12,
              top: 14,
              child: MapToolbar(
                activeTool: activeTool,
                onToolSelected: state.openTool,
                maxHeight: constraints.maxHeight - 28,
              ),
            ),
            if (activeTool != null && !isMobile)
              Positioned(
                left: 76,
                top: 16,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: drawerMaxHeight),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(-0.04, 0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: KeyedSubtree(
                      key: ValueKey(activeTool),
                      child: MapDrawer(tool: activeTool, onClose: state.closeTool),
                    ),
                  ),
                ),
              ),
            Positioned(
              top: 16,
              right: 16,
              child: _MapModeChip(state: state),
            ),
            Positioned(
              top: 64,
              right: 16,
              child: _MapControls(
                onZoomIn: () {
                  if (!_ready) return;
                  _mapController.move(
                    _mapController.camera.center,
                    _mapController.camera.zoom + 1,
                  );
                },
                onZoomOut: () {
                  if (!_ready) return;
                  _mapController.move(
                    _mapController.camera.center,
                    _mapController.camera.zoom - 1,
                  );
                },
                onFit: () => _fitAll(state),
                onLocate: () async {
                  final result = await LocationService.currentPosition();
                  if (!context.mounted) return;
                  _mapController.move(result.position, 17);
                  state.setPickedLocation(result.position);
                  if (result.message != null) {
                    showToast(context, result.message!, icon: Icons.my_location_rounded);
                  }
                },
              ),
            ),
            if (!isMobile)
              Positioned(
                left: 16,
                bottom: 16,
                child: _MapLegend(state: state),
              ),
            if (state.selectedAsset != null)
              Positioned(
                right: 12,
                bottom: 12,
                child: _SelectedAssetCard(
                  asset: state.selectedAsset!,
                  estimate: state.estimateForAsset(state.selectedAsset!),
                  width: isMobile ? constraints.maxWidth - 24 : 306,
                  onClose: () => state.selectAsset(null),
                  onEdit: () {
                    state.openTool(MapTool.editAsset);
                  },
                  onNavigate: () => _openInMaps(state.selectedAsset!),
                  linkedCount:
                      state.grievancesForAsset(state.selectedAsset!.id).length,
                ),
              ),
            if (state.measurePoints.isNotEmpty || activeTool == MapTool.measure)
              Positioned(
                bottom: 16,
                left: 0,
                right: 0,
                child: Center(
                  child: _MeasureChip(
                    distance: state.measurePoints.length >= 2
                        ? const Distance().as(
                            LengthUnit.Meter,
                            state.measurePoints[0],
                            state.measurePoints[1],
                          )
                        : 0,
                    radius: state.measureRadiusMeters,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _openInMaps(Asset asset) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${asset.latitude},${asset.longitude}',
    );
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      showToast(context, 'Could not open Google Maps.', isError: true);
    }
  }
}

class _AssetPin extends StatelessWidget {
  const _AssetPin({
    required this.asset,
    required this.selected,
    required this.onTap,
  });

  final Asset asset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final size = selected ? 38.0 : 30.0;
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: selected ? asset.category.color : AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? Colors.white : asset.condition.color,
                  width: selected ? 2.5 : 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.ink.withValues(alpha: 0.22),
                    blurRadius: selected ? 12 : 6,
                    offset: const Offset(0, 3),
                  ),
                  if (selected)
                    BoxShadow(
                      color: asset.category.color.withValues(alpha: 0.35),
                      blurRadius: 16,
                      spreadRadius: 3,
                    ),
                ],
              ),
              child: Icon(
                asset.category.icon,
                size: selected ? 19 : 15,
                color: selected ? Colors.white : asset.category.color,
              ),
            ),
            if (selected)
              CustomPaint(
                size: const Size(10, 6),
                painter: _PointerPainter(asset.category.color),
              ),
          ],
        ),
      ),
    );
  }
}

class _PointerPainter extends CustomPainter {
  const _PointerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PointerPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _PickedPin extends StatelessWidget {
  const _PickedPin({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.emerald,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: AppColors.fabShadow,
            ),
            child: const Icon(Icons.add_location_alt_rounded, color: Colors.white, size: 17),
          ),
          CustomPaint(
            size: const Size(10, 6),
            painter: const _PointerPainter(AppColors.emerald),
          ),
        ],
      ),
    );
  }
}

class _MeasureMarker extends StatelessWidget {
  const _MeasureMarker({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
        boxShadow: AppColors.cardShadow,
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color),
      ),
    );
  }
}

class _MapModeChip extends StatelessWidget {
  const _MapModeChip({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(state.baseLayer.icon, size: 14, color: AppColors.indigo),
          const SizedBox(width: 6),
          Text(
            state.baseLayer.label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(width: 7),
          Container(width: 1, height: 12, color: AppColors.border),
          const SizedBox(width: 7),
          Text(
            '${state.visibleAssets.length} assets',
            style: const TextStyle(fontSize: 10, color: AppColors.inkMuted),
          ),
        ],
      ),
    );
  }
}

class _MapControls extends StatelessWidget {
  const _MapControls({
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onFit,
    required this.onLocate,
  });

  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onFit;
  final VoidCallback onLocate;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MapControlButton(icon: Icons.add_rounded, tooltip: 'Zoom in', onTap: onZoomIn),
          const Divider(height: 1, indent: 6, endIndent: 6),
          _MapControlButton(
            icon: Icons.remove_rounded,
            tooltip: 'Zoom out',
            onTap: onZoomOut,
          ),
          const Divider(height: 1, indent: 6, endIndent: 6),
          _MapControlButton(
            icon: Icons.fit_screen_rounded,
            tooltip: 'Fit all assets',
            onTap: onFit,
          ),
          const Divider(height: 1, indent: 6, endIndent: 6),
          _MapControlButton(
            icon: Icons.my_location_rounded,
            tooltip: 'Jump to my GPS location',
            onTap: onLocate,
          ),
        ],
      ),
    );
  }
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9),
          child: SizedBox(
            width: 36,
            height: 34,
            child: Icon(icon, size: 17, color: AppColors.inkSecondary),
          ),
        ),
      ),
    );
  }
}

class _MapLegend extends StatelessWidget {
  const _MapLegend({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 232,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.97),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.legend_toggle_rounded, size: 14, color: AppColors.indigo),
              const SizedBox(width: 6),
              const Text(
                'MAP LEGEND',
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                  color: AppColors.inkMuted,
                ),
              ),
              const Spacer(),
              Text(
                '${state.visibleAssets.length} shown',
                style: const TextStyle(fontSize: 8.5, color: AppColors.inkMuted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: AssetCategory.values.map((category) {
              return SizedBox(
                width: 102,
                child: DotLabel(
                  color: category.color,
                  label: category.label,
                  fontSize: 9.5,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          Container(height: 1, color: AppColors.border),
          const SizedBox(height: 7),
          Row(
            children: AssetCondition.values.map((condition) {
              return Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: condition.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        condition.shortLabel,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 8.5,
                          color: AppColors.inkMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 6),
          const Text(
            '© OpenStreetMap contributors · Esri imagery',
            style: TextStyle(fontSize: 7.5, color: AppColors.inkFaint),
          ),
        ],
      ),
    );
  }
}

class _SelectedAssetCard extends StatelessWidget {
  const _SelectedAssetCard({
    required this.asset,
    required this.estimate,
    required this.onClose,
    required this.onEdit,
    required this.onNavigate,
    required this.linkedCount,
    this.width = 306,
  });

  final Asset asset;
  final RepairEstimate estimate;
  final VoidCallback onClose;
  final VoidCallback onEdit;
  final VoidCallback onNavigate;
  final int linkedCount;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: AppCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconTile(
                  icon: asset.category.icon,
                  color: asset.category.color,
                  tint: asset.category.tint,
                  size: 36,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        asset.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          ConditionBadge(asset.condition, dense: true),
                          const SizedBox(width: 5),
                          CategoryBadge(asset.category, dense: true),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onClose,
                  tooltip: 'Deselect',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close_rounded, size: 15),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _MiniFact(
                    icon: Icons.grid_view_rounded,
                    label: 'Ward ${asset.wardNumber}',
                  ),
                ),
                Expanded(
                  child: _MiniFact(
                    icon: Icons.groups_rounded,
                    label: Formatters.number(asset.populationServed),
                  ),
                ),
                Expanded(
                  child: _MiniFact(
                    icon: Icons.notifications_active_rounded,
                    label: '$linkedCount tickets',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            _RepairEstimateStrip(estimate: estimate),
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onEdit,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 14),
                    label: const Text('Edit', style: TextStyle(fontSize: 10.5)),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onNavigate,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                    icon: const Icon(Icons.navigation_rounded, size: 14),
                    label: const Text('Navigate', style: TextStyle(fontSize: 10.5)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RepairEstimateStrip extends StatelessWidget {
  const _RepairEstimateStrip({required this.estimate});

  final RepairEstimate estimate;

  @override
  Widget build(BuildContext context) {
    final damaged = estimate.damagedAssets > 0;
    final priced = estimate.lineItems.isNotEmpty;
    final accent = damaged ? AppColors.amber : AppColors.emerald;
    final tint = damaged ? AppColors.amberSoft : AppColors.emeraldSoft;
    final title = !damaged
        ? 'Operational · no repair cost'
        : priced
            ? 'Automatic repair estimate'
            : 'Estimate pending material pricing';
    final material = priced ? estimate.lineItems.first : null;

    return Tooltip(
      message: priced
          ? 'Includes materials, labour, contingency and GST from the current budget model.'
          : 'No priced repair is required for this asset.',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: tint,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: accent.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(
              damaged ? Icons.engineering_outlined : Icons.verified_outlined,
              size: 15,
              color: accent,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                  if (material != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${material.materialName} · ${material.quantity} ${material.unit}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 9, color: AppColors.inkMuted),
                    ),
                  ],
                ],
              ),
            ),
            if (priced) ...[
              const SizedBox(width: 6),
              Text(
                Formatters.inr(estimate.total),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MiniFact extends StatelessWidget {
  const _MiniFact({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 11.5, color: AppColors.inkMuted),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w500,
              color: AppColors.inkSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _MeasureChip extends StatelessWidget {
  const _MeasureChip({required this.distance, required this.radius});

  final double distance;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(8),
        boxShadow: AppColors.floatingShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.straighten_rounded, size: 13, color: Colors.white70),
          const SizedBox(width: 6),
          Text(
            distance > 0 ? Formatters.distance(distance) : 'Place two points',
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 9),
          Container(width: 1, height: 11, color: Colors.white24),
          const SizedBox(width: 9),
          Text(
            'r = ${radius.round()} m',
            style: const TextStyle(fontSize: 9.5, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}
