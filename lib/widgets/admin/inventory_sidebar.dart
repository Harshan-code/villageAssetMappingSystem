import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/csv_exports.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/web_download.dart';
import '../../models/enums.dart';
import '../../providers/app_state_provider.dart';

import '../common/controls.dart';
import '../common/dialogs.dart';
import '../common/metrics.dart';
import '../common/tab_layout.dart';

class InventorySidebar extends StatelessWidget {
  const InventorySidebar({super.key, this.onAddMaterial, this.onImport});

  final VoidCallback? onAddMaterial;
  final VoidCallback? onImport;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return SidebarPanel(
      width: 306,
      footer: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onAddMaterial,
              style: FilledButton.styleFrom(minimumSize: const Size(0, 38)),
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Add material', style: TextStyle(fontSize: 11.5)),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onImport,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              icon: const Icon(Icons.upload_file_rounded, size: 15),
              label: const Text('Bulk import CSV/XLSX', style: TextStyle(fontSize: 11)),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: () {
                downloadTextFile(
                  fileName: 'village_asset_map_inventory_registry.csv',
                  content: CsvExports.inventory(state.inventory),
                );
                showToast(context, 'Inventory registry exported as CSV.');
              },
              style: TextButton.styleFrom(minimumSize: const Size(0, 32)),
              icon: const Icon(Icons.download_rounded, size: 15),
              label: const Text('Export registry', style: TextStyle(fontSize: 11)),
            ),
          ),
        ],
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: AppColors.emeraldGradient,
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
                    child: const Icon(Icons.inventory_2_rounded, color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PRICE REGISTRY',
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                            color: Colors.white70,
                          ),
                        ),
                        Text(
                          'Materials & stock',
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
                      '${state.inventory.length} SKUs',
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
                'Registry value ${Formatters.compactInr(state.inventoryValue)} · '
                '${state.lowStockCount} low stock alerts.',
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
                label: 'Inventory value',
                value: Formatters.compactInr(state.inventoryValue),
                icon: Icons.currency_rupee_rounded,
                color: AppColors.emerald,
                tint: AppColors.emeraldSoft,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: MetricTile(
                label: 'Out of stock',
                value: '${state.outOfStockCount}',
                icon: Icons.remove_shopping_cart_rounded,
                color: AppColors.rose,
                tint: AppColors.roseSoft,
              ),
            ),
          ],
        ),
        SidebarSection(
          title: 'Search registry',
          subtitle: 'Material name, category or unit',
          child: AppSearchField(
            hint: 'Search materials…',
            onChanged: state.setInventorySearch,
            dense: true,
          ),
        ),
        SidebarSection(
          title: 'Stock filter',
          subtitle: 'Inventory health view',
          child: Column(
            children: StockFilter.values.map((filter) {
              final count = switch (filter) {
                StockFilter.all => state.inventory.length,
                StockFilter.inStock => state.inventory
                    .where((item) => !item.isLowStock(state.lowStockThreshold) && !item.isOutOfStock)
                    .length,
                StockFilter.lowStock => state.lowStockCount,
                StockFilter.outOfStock => state.outOfStockCount,
              };
              return SelectableRow(
                label: filter.label,
                icon: filter.icon,
                count: count,
                selected: state.stockFilter == filter,
                onTap: () => state.setStockFilter(filter),
                dense: true,
                color: switch (filter) {
                  StockFilter.lowStock => AppColors.amber,
                  StockFilter.outOfStock => AppColors.rose,
                  StockFilter.inStock => AppColors.emerald,
                  StockFilter.all => AppColors.indigo,
                },
                tint: switch (filter) {
                  StockFilter.lowStock => AppColors.amberSoft,
                  StockFilter.outOfStock => AppColors.roseSoft,
                  StockFilter.inStock => AppColors.emeraldSoft,
                  StockFilter.all => AppColors.indigoSoft,
                },
              );
            }).toList(),
          ),
        ),
        SidebarSection(
          title: 'Low-stock threshold',
          subtitle: 'Used for alerts and estimator safety',
          child: LabeledSlider(
            label: 'Alert when qty ≤',
            value: state.lowStockThreshold,
            min: 5,
            max: 120,
            divisions: 23,
            suffix: ' units',
            onChanged: state.setLowStockThreshold,
          ),
        ),
        SidebarSection(
          title: 'Material categories',
          subtitle: 'Tap to scope the table',
          trailing: state.inventoryCategory != null
              ? TextButton(
                  onPressed: () => state.setInventoryCategory(state.inventoryCategory),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Clear', style: TextStyle(fontSize: 10)),
                )
              : null,
          child: Column(
            children: state.materialGroups.map((group) {
              return SelectableRow(
                label: group.name,
                meta: '${group.count} materials · ${Formatters.compactInr(group.value)}',
                icon: Icons.category_rounded,
                count: group.count,
                selected: state.inventoryCategory == group.name,
                onTap: () => state.setInventoryCategory(group.name),
                dense: true,
              );
            }).toList(),
          ),
        ),
        SidebarSection(
          title: 'Template',
          subtitle: 'CSV columns for Excel/Sheets import',
          child: OutlinedButton.icon(
            onPressed: () {
              downloadTextFile(
                fileName: 'village_asset_map_inventory_template.csv',
                content: CsvExports.inventoryTemplate(),
              );
              showToast(context, 'Inventory template downloaded.');
            },
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36)),
            icon: const Icon(Icons.description_outlined, size: 15),
            label: const Text('Download CSV template', style: TextStyle(fontSize: 11)),
          ),
        ),
        SidebarSection(
          title: 'Registry quality',
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              SoftChip(
                label: '${state.lowStockCount} low',
                icon: Icons.warning_amber_rounded,
                color: AppColors.amber,
                tint: AppColors.amberSoft,
              ),
              SoftChip(
                label: '${state.outOfStockCount} out',
                icon: Icons.remove_circle_outline_rounded,
                color: AppColors.rose,
                tint: AppColors.roseSoft,
              ),
              SoftChip(
                label: '${state.inventoryCategories.length} groups',
                icon: Icons.folder_rounded,
                color: AppColors.indigo,
                tint: AppColors.indigoSoft,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
