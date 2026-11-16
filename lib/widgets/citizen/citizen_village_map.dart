import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/demo_data.dart';
import '../../models/asset_model.dart';
import '../../providers/app_state_provider.dart';
import '../common/badges.dart';
import '../common/dialogs.dart';

class CitizenVillageMap extends StatefulWidget {
  const CitizenVillageMap({super.key, this.height = 360});

  final double height;

  @override
  State<CitizenVillageMap> createState() => _CitizenVillageMapState();
}

class _CitizenVillageMapState extends State<CitizenVillageMap> {
  final MapController _controller = MapController();
  Asset? _selected;
  bool _ready = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _fit(List<Asset> assets) {
    if (!_ready || assets.isEmpty) return;
    final points = assets.map((a) => a.position).toList();
    if (points.length == 1) {
      _controller.move(points.first, 16.5);
      return;
    }
    _controller.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(points),
        padding: const EdgeInsets.all(36),
      ),
    );
  }

  Future<void> _openDirections(Asset asset) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${asset.latitude},${asset.longitude}',
    );
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      showToast(context, 'Could not open Google Maps.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final assets = state.assets;
    final selectedEstimate =
        _selected == null ? null : state.estimateForAsset(_selected!);

    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _controller,
            options: MapOptions(
              initialCenter: DemoData.villageCenter,
              initialZoom: 15,
              minZoom: 12,
              maxZoom: 19,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
              onMapReady: () {
                _ready = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _fit(assets);
                });
              },
              onTap: (_, __) => setState(() => _selected = null),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'in.villageassetmap.app',
                maxZoom: 19,
              ),
              MarkerLayer(
                markers: assets.map((asset) {
                  final selected = _selected?.id == asset.id;
                  return Marker(
                    point: asset.position,
                    width: selected ? 44 : 34,
                    height: selected ? 48 : 38,
                    child: GestureDetector(
                      onTap: () => setState(() => _selected = asset),
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: Container(
                          decoration: BoxDecoration(
                            color: selected ? asset.category.color : AppColors.surface,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected ? Colors.white : asset.condition.color,
                              width: 2,
                            ),
                            boxShadow: AppColors.cardShadow,
                          ),
                          child: Icon(
                            asset.category.icon,
                            size: selected ? 20 : 15,
                            color: selected ? Colors.white : asset.category.color,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.map_rounded, size: 14, color: AppColors.indigo),
                  const SizedBox(width: 6),
                  Text(
                    'Village Asset Map · ${assets.length} assets',
                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.ink),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 12,
            right: 12,
            child: Column(
              children: [
                _MapBtn(icon: Icons.add_rounded, tooltip: 'Zoom in', onTap: () => _controller.move(_controller.camera.center, _controller.camera.zoom + 1)),
                const SizedBox(height: 6),
                _MapBtn(icon: Icons.remove_rounded, tooltip: 'Zoom out', onTap: () => _controller.move(_controller.camera.center, _controller.camera.zoom - 1)),
                const SizedBox(height: 6),
                _MapBtn(icon: Icons.fit_screen_rounded, tooltip: 'Fit all', onTap: () => _fit(assets)),
              ],
            ),
          ),
          if (_selected != null)
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppColors.floatingShadow,
                ),
                child: Row(
                  children: [
                    IconTile(icon: _selected!.category.icon, color: _selected!.category.color, tint: _selected!.category.tint, size: 38),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _selected!.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink),
                          ),
                          const SizedBox(height: 3),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              ConditionBadge(_selected!.condition, dense: true),
                              CategoryBadge(_selected!.category, dense: true),
                              Text('Ward ${_selected!.wardNumber}', style: const TextStyle(fontSize: 10, color: AppColors.inkMuted)),
                            ],
                          ),
                          if (_selected!.isDamaged && selectedEstimate != null) ...[
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                const Icon(Icons.engineering_outlined, size: 12, color: AppColors.amber),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    'Est. repair ${Formatters.inr(selectedEstimate.total)} · materials + labour + GST',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.amber,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: () => _openDirections(_selected!),
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 12)),
                      icon: const Icon(Icons.navigation_rounded, size: 15),
                      label: const Text('Navigate', style: TextStyle(fontSize: 11)),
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

class _MapBtn extends StatelessWidget {
  const _MapBtn({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.border),
        ),
        elevation: 2,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: SizedBox(width: 36, height: 34, child: Icon(icon, size: 17, color: AppColors.inkSecondary)),
        ),
      ),
    );
  }
}
