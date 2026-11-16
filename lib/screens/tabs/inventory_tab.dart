import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/csv_exports.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/web_download.dart';
import '../../models/enums.dart';
import '../../models/inventory_model.dart';
import '../../providers/app_state_provider.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/badges.dart';
import '../../widgets/common/dialogs.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/metrics.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/tab_layout.dart';

class InventoryTab extends StatelessWidget {
  const InventoryTab({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final items = state.filteredInventory;

    return TabCanvas(
      children: [
        PageHeader(
          eyebrow: 'Government price registry',
          title: 'Material inventory and unit costs',
          subtitle:
              '${state.inventory.length} materials · ${state.inventoryCategories.length} groups · '
              'used by the repair-cost estimator and procurement planning.',
          icon: Icons.inventory_2_rounded,
          trailing: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SoftChip(
                label: Formatters.compactInr(state.inventoryValue),
                icon: Icons.currency_rupee_rounded,
                color: AppColors.emerald,
                tint: AppColors.emeraldSoft,
              ),
              OutlinedButton.icon(
                onPressed: () => _showImportDialog(context),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                icon: const Icon(Icons.upload_file_rounded, size: 16),
                label: const Text('Bulk import', style: TextStyle(fontSize: 12)),
              ),
              FilledButton.icon(
                onPressed: () => _showItemDialog(context),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Add material', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
        AdaptiveGrid(
          children: [
            KpiCard(
              label: 'Registry value',
              value: Formatters.compactInr(state.inventoryValue),
              icon: Icons.account_balance_wallet_rounded,
              accent: AppColors.emerald,
              tint: AppColors.emeraldSoft,
              caption: 'Stock quantity × official unit cost',
            ),
            KpiCard(
              label: 'Material SKUs',
              value: '${state.inventory.length}',
              icon: Icons.inventory_rounded,
              accent: AppColors.indigo,
              tint: AppColors.indigoSoft,
              caption: '${state.inventoryCategories.length} infrastructure groups',
            ),
            KpiCard(
              label: 'Low stock alerts',
              value: '${state.lowStockCount}',
              icon: Icons.warning_amber_rounded,
              accent: AppColors.amber,
              tint: AppColors.amberSoft,
              caption: 'Threshold ${state.lowStockThreshold.round()} units',
            ),
            KpiCard(
              label: 'Out of stock',
              value: '${state.outOfStockCount}',
              icon: Icons.remove_shopping_cart_rounded,
              accent: AppColors.rose,
              tint: AppColors.roseSoft,
              caption: 'Procurement action needed',
            ),
          ],
        ),
        _InventoryScopeBar(state: state, visibleCount: items.length),
        AppCard(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(
                title: 'Official material price registry',
                subtitle: 'Sortable list · used directly in automated repair estimates',
                icon: Icons.table_chart_rounded,
                iconColor: AppColors.indigo,
                trailing: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        downloadTextFile(
                          fileName: 'village_asset_map_inventory_template.csv',
                          content: CsvExports.inventoryTemplate(),
                        );
                        showToast(context, 'CSV import template downloaded.');
                      },
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 34)),
                      icon: const Icon(Icons.description_outlined, size: 14),
                      label: const Text('Template', style: TextStyle(fontSize: 10.5)),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        downloadTextFile(
                          fileName: 'village_asset_map_inventory_registry.csv',
                          content: CsvExports.inventory(state.inventory),
                        );
                        showToast(context, 'Inventory exported as CSV.');
                      },
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 34)),
                      icon: const Icon(Icons.download_rounded, size: 14),
                      label: const Text('Export', style: TextStyle(fontSize: 10.5)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (items.isEmpty)
                const EmptyState(
                  icon: Icons.inventory_2_rounded,
                  title: 'No materials match this view',
                  message: 'Adjust the stock/category filters or add a material to the registry.',
                  compact: true,
                )
              else ...[
                LayoutBuilder(
                  builder: (context, constraints) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (constraints.maxWidth >= 620) _InventoryHeader(state: state),
                        for (final item in items)
                          _InventoryRow(
                            key: ValueKey(item.id),
                            item: item,
                            threshold: state.lowStockThreshold,
                            onEdit: () => _showItemDialog(context, item: item),
                            onDelete: () => _deleteItem(context, item),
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

  Future<void> _showItemDialog(BuildContext context, {InventoryItem? item}) async {
    await showInventoryItemDialog(context, item: item);
  }

  Future<void> _deleteItem(BuildContext context, InventoryItem item) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Remove material?',
      message: '“${item.materialName}” will be removed from the official price registry.',
      confirmLabel: 'Remove',
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed || !context.mounted) return;
    final ok = await context.read<AppState>().deleteInventoryItem(item.id);
    if (context.mounted) {
      showToast(
        context,
        ok ? 'Material removed.' : (context.read<AppState>().error ?? 'Could not remove material.'),
        isError: !ok,
      );
    }
  }

  Future<void> _showImportDialog(BuildContext context) async {
    await showInventoryImportDialog(context);
  }
}

Future<void> showInventoryItemDialog(BuildContext context, {InventoryItem? item}) async {
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => InventoryItemDialog(item: item),
  );
  if (saved == true && context.mounted) {
    showToast(context, item == null ? 'Material added to registry.' : 'Material updated.');
  }
}

Future<void> showInventoryImportDialog(BuildContext context) async {
  final count = await showDialog<int>(
    context: context,
    builder: (_) => const InventoryImportDialog(),
  );
  if (count != null && count > 0 && context.mounted) {
    showToast(context, '$count inventory rows merged into the registry.');
  }
}

class _InventoryScopeBar extends StatelessWidget {
  const _InventoryScopeBar({required this.state, required this.visibleCount});

  final AppState state;
  final int visibleCount;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Wrap(
        spacing: 7,
        runSpacing: 7,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SoftChip(label: '$visibleCount results', icon: Icons.filter_list_rounded),
          SoftChip(
            label: state.inventoryCategory ?? 'All material groups',
            icon: Icons.category_rounded,
            color: AppColors.teal,
            tint: AppColors.tealSoft,
            selected: state.inventoryCategory != null,
            onTap: state.inventoryCategory == null
                ? null
                : () => state.setInventoryCategory(state.inventoryCategory),
          ),
          SoftChip(
            label: state.stockFilter.label,
            icon: state.stockFilter.icon,
            color: AppColors.amber,
            tint: AppColors.amberSoft,
            selected: state.stockFilter != StockFilter.all,
            onTap: state.stockFilter == StockFilter.all
                ? null
                : () => state.setStockFilter(StockFilter.all),
          ),
          if (state.inventorySearch.trim().isNotEmpty)
            SoftChip(
              label: 'Search: ${state.inventorySearch.trim()}',
              icon: Icons.search_rounded,
              color: AppColors.violet,
              tint: AppColors.violetSoft,
              onTap: () => state.setInventorySearch(''),
            ),
        ],
      ),
    );
  }
}

class _InventoryHeader extends StatelessWidget {
  const _InventoryHeader({required this.state});

  final AppState state;

  Widget _sort(String label, InventorySortField field, {int flex = 2, TextAlign align = TextAlign.left}) {
    final active = state.inventorySortField == field;
    final icon = active
        ? (state.inventorySortDirection == SortDirection.ascending
            ? Icons.arrow_upward_rounded
            : Icons.arrow_downward_rounded)
        : Icons.unfold_more_rounded;
    return Expanded(
      flex: flex,
      child: InkWell(
        onTap: () => state.toggleInventorySort(field),
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            mainAxisAlignment:
                align == TextAlign.right ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              Flexible(
                child: Text(
                  label,
                  textAlign: align,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: active ? AppColors.indigo : AppColors.inkMuted,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Icon(icon, size: 11, color: active ? AppColors.indigo : AppColors.inkFaint),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _sort('MATERIAL', InventorySortField.name, flex: 5),
          _sort('CATEGORY', InventorySortField.category, flex: 3),
          _sort('UNIT COST', InventorySortField.cost, flex: 2, align: TextAlign.right),
          _sort('STOCK', InventorySortField.stock, flex: 2, align: TextAlign.right),
          const SizedBox(width: 94, child: Text('STATUS / ACTIONS', textAlign: TextAlign.right, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 0.6, color: AppColors.inkMuted))),
        ],
      ),
    );
  }
}

class _InventoryRow extends StatelessWidget {
  const _InventoryRow({
    super.key,
    required this.item,
    required this.threshold,
    required this.onEdit,
    required this.onDelete,
  });

  final InventoryItem item;
  final double threshold;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 620) return _buildCard(context);
        return _buildRow(context);
      },
    );
  }

  /// Phones get a stacked card instead of the wide registry row.
  Widget _buildCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.canvasDeep)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.materialName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.category} · ${item.unitMetric.label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, color: AppColors.inkMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StockBadge(quantity: item.stockQuantity, threshold: threshold, dense: true),
            ],
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _RowFact(
                icon: Icons.currency_rupee_rounded,
                label: '${Formatters.inr(item.unitCostInr)} / ${item.unitMetric.shortLabel}',
              ),
              _RowFact(
                icon: Icons.inventory_2_outlined,
                label: '${item.stockQuantity} ${item.unitMetric.shortLabel} in stock',
                color: item.isOutOfStock
                    ? AppColors.rose
                    : item.isLowStock(threshold)
                        ? AppColors.amber
                        : AppColors.inkSecondary,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: onEdit,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: const Icon(Icons.edit_outlined, size: 15),
                label: const Text('Edit', style: TextStyle(fontSize: 11)),
              ),
              const SizedBox(width: 2),
              TextButton.icon(
                onPressed: onDelete,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  foregroundColor: AppColors.rose,
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 15),
                label: const Text('Remove', style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRow(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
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
                  '${item.unitMetric.label} · value ${Formatters.compactInr(item.stockValue)}',
                  style: const TextStyle(fontSize: 9.5, color: AppColors.inkMuted),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              item.category,
              style: const TextStyle(fontSize: 10.5, color: AppColors.inkSecondary),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              Formatters.inr(item.unitCostInr),
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.ink),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              '${item.stockQuantity} ${item.unitMetric.shortLabel}',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: item.isOutOfStock
                    ? AppColors.rose
                    : item.isLowStock(threshold)
                        ? AppColors.amber
                        : AppColors.ink,
              ),
            ),
          ),
          SizedBox(
            width: 94,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                StockBadge(quantity: item.stockQuantity, threshold: threshold, dense: true),
                const SizedBox(width: 2),
                IconButton(
                  onPressed: onEdit,
                  tooltip: 'Edit material',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.edit_outlined, size: 15),
                ),
                IconButton(
                  onPressed: onDelete,
                  tooltip: 'Remove material',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.delete_outline_rounded, size: 15, color: AppColors.rose),
                ),
              ],
            ),
          ),
        ],
      ),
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
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: color ?? AppColors.inkSecondary,
          ),
        ),
      ],
    );
  }
}

class InventoryItemDialog extends StatefulWidget {
  const InventoryItemDialog({super.key, this.item});

  final InventoryItem? item;

  @override
  State<InventoryItemDialog> createState() => _InventoryItemDialogState();
}

class _InventoryItemDialogState extends State<InventoryItemDialog> {
  late final TextEditingController _name =
      TextEditingController(text: widget.item?.materialName ?? '');
  late final TextEditingController _category =
      TextEditingController(text: widget.item?.category ?? '');
  late final TextEditingController _cost =
      TextEditingController(text: widget.item?.unitCostInr.toStringAsFixed(2) ?? '');
  late final TextEditingController _stock =
      TextEditingController(text: '${widget.item?.stockQuantity ?? 0}');
  late UnitMetric _unit = widget.item?.unitMetric ?? UnitMetric.pieces;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _cost.dispose();
    _stock.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || _category.text.trim().isEmpty) {
      showToast(context, 'Material name and category are required.', isError: true);
      return;
    }
    final cost = double.tryParse(_cost.text.trim()) ?? 0;
    final stock = int.tryParse(_stock.text.trim()) ?? 0;
    if (cost < 0 || stock < 0) {
      showToast(context, 'Cost and stock must be zero or positive.', isError: true);
      return;
    }
    setState(() => _saving = true);
    final state = context.read<AppState>();
    final item = InventoryItem(
      id: widget.item?.id ?? const Uuid().v4(),
      materialName: _name.text.trim(),
      category: _category.text.trim(),
      unitMetric: _unit,
      unitCostInr: cost,
      stockQuantity: stock,
    );
    final ok = await state.saveInventoryItem(item, isNew: widget.item == null);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      showToast(context, state.error ?? 'Could not save material.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final categories = {
      ...state.inventoryCategories,
      ...AssetCategory.values.map((e) => e.label),
      'General',
    }.toList()..sort();

    return AppDialogShell(
      title: widget.item == null ? 'Add material' : 'Edit material',
      subtitle: 'Official registry entry used by repair-cost estimation.',
      icon: Icons.inventory_2_rounded,
      iconColor: AppColors.emerald,
      maxWidth: 560,
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          OutlinedButton(
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: 10),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.save_rounded, size: 16),
            label: Text(_saving ? 'Saving…' : 'Save material'),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Material name', prefixIcon: Icon(Icons.badge_outlined, size: 18)),
          ),
          const SizedBox(height: 12),
          Autocomplete<String>(
            initialValue: TextEditingValue(text: _category.text),
            optionsBuilder: (value) {
              final query = value.text.trim().toLowerCase();
              if (query.isEmpty) return categories;
              return categories.where((c) => c.toLowerCase().contains(query));
            },
            onSelected: (value) => _category.text = value,
            fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
              controller.text = _category.text;
              controller.selection = TextSelection.fromPosition(TextPosition(offset: controller.text.length));
              return TextField(
                controller: controller,
                focusNode: focusNode,
                onChanged: (value) => _category.text = value,
                decoration: const InputDecoration(labelText: 'Category', prefixIcon: Icon(Icons.category_outlined, size: 18)),
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<UnitMetric>(
                  value: _unit,
                  decoration: const InputDecoration(labelText: 'Unit metric'),
                  items: UnitMetric.values
                      .map((unit) => DropdownMenuItem(value: unit, child: Text('${unit.label} (${unit.shortLabel})', style: const TextStyle(fontSize: 12.5))))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _unit = value);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _cost,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Unit cost (₹)', prefixIcon: Icon(Icons.currency_rupee_rounded, size: 18)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _stock,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Stock quantity', prefixIcon: Icon(Icons.inventory_rounded, size: 18)),
          ),
        ],
      ),
    );
  }
}

class InventoryImportDialog extends StatefulWidget {
  const InventoryImportDialog({super.key});

  @override
  State<InventoryImportDialog> createState() => _InventoryImportDialogState();
}

class _InventoryImportDialogState extends State<InventoryImportDialog> {
  List<InventoryItem> _parsed = [];
  String? _fileName;
  String? _error;
  bool _importing = false;

  Future<void> _pickFile() async {
    setState(() {
      _error = null;
    });
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['csv', 'xlsx', 'xls'],
      );
      if (files.isEmpty) return;
      final file = files.single;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        setState(() => _error = 'Could not read file bytes.');
        return;
      }
      final ext = (file.extension ?? '').toLowerCase();
      final items = ext == 'csv' ? _parseCsv(bytes) : _parseExcel(bytes);
      setState(() {
        _fileName = file.name;
        _parsed = items;
        _error = items.isEmpty
            ? 'No valid rows found. Use columns: material_name, category, unit_metric, unit_cost_inr, stock_quantity.'
            : null;
      });
    } catch (error) {
      setState(() => _error = 'Import failed: $error');
    }
  }

  List<InventoryItem> _parseCsv(Uint8List bytes) {
    final text = String.fromCharCodes(bytes);
    final rows = Csv().decode(text);
    return _rowsToItems(rows);
  }

  List<InventoryItem> _parseExcel(Uint8List bytes) {
    final excel = Excel.decodeBytes(bytes);
    if (excel.tables.isEmpty) return const [];
    final sheet = excel.tables.values.first;
    final rows = sheet.rows
        .map((row) => row.map((cell) => _cellValue(cell?.value)).toList())
        .toList();
    return _rowsToItems(rows);
  }

  String _cellValue(dynamic value) {
    if (value == null) return '';
    if (value is TextCellValue) return value.value.text ?? '';
    return value.toString();
  }

  List<InventoryItem> _rowsToItems(List<List<dynamic>> rows) {
    if (rows.isEmpty) return const [];
    final header = rows.first.map((e) => e.toString().trim().toLowerCase()).toList();
    int idx(String name, int fallback) {
      final i = header.indexOf(name);
      return i >= 0 ? i : fallback;
    }

    final nameIdx = idx('material_name', 0);
    final categoryIdx = idx('category', 1);
    final unitIdx = idx('unit_metric', 2);
    final costIdx = idx('unit_cost_inr', 3);
    final stockIdx = idx('stock_quantity', 4);

    final out = <InventoryItem>[];
    for (var i = 1; i < rows.length; i++) {
      final row = rows[i];
      if (row.isEmpty) continue;
      String at(int index) => index >= 0 && index < row.length ? row[index].toString().trim() : '';
      final name = at(nameIdx);
      if (name.isEmpty || name.toLowerCase() == 'material_name') continue;
      final category = at(categoryIdx).isEmpty ? 'General' : at(categoryIdx);
      final unit = UnitMetric.fromLabel(at(unitIdx).isEmpty ? 'pieces' : at(unitIdx));
      final cost = double.tryParse(at(costIdx).replaceAll(',', '')) ?? 0;
      final stock = int.tryParse(at(stockIdx).replaceAll(',', '')) ?? 0;
      out.add(
        InventoryItem(
          id: const Uuid().v4(),
          materialName: name,
          category: category,
          unitMetric: unit,
          unitCostInr: cost < 0 ? 0 : cost,
          stockQuantity: stock < 0 ? 0 : stock,
        ),
      );
    }
    return out;
  }

  Future<void> _import() async {
    if (_parsed.isEmpty) return;
    setState(() => _importing = true);
    final count = await context.read<AppState>().importInventoryItems(_parsed);
    if (!mounted) return;
    Navigator.of(context).pop(count);
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogShell(
      title: 'Bulk import price registry',
      subtitle: 'Merge CSV or Excel rows by material name into the official registry.',
      icon: Icons.upload_file_rounded,
      iconColor: AppColors.indigo,
      maxWidth: 640,
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton.icon(
            onPressed: () {
              downloadTextFile(
                fileName: 'village_asset_map_inventory_template.csv',
                content: CsvExports.inventoryTemplate(),
              );
              showToast(context, 'Template downloaded.');
            },
            icon: const Icon(Icons.description_outlined, size: 15),
            label: const Text('Download template', style: TextStyle(fontSize: 11)),
          ),
          Row(
            children: [
              OutlinedButton(onPressed: _importing ? null : () => Navigator.of(context).pop(), child: const Text('Cancel')),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: _importing || _parsed.isEmpty ? null : _import,
                icon: _importing
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.cloud_upload_rounded, size: 16),
                label: Text(_importing ? 'Importing…' : 'Import ${_parsed.length} rows'),
              ),
            ],
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.indigoMist,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.indigo.withValues(alpha: 0.18)),
            ),
            child: Column(
              children: [
                const Icon(Icons.table_view_rounded, size: 28, color: AppColors.indigo),
                const SizedBox(height: 8),
                Text(
                  _fileName ?? 'Choose a CSV or XLSX file',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Expected columns: material_name, category, unit_metric, unit_cost_inr, stock_quantity',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, height: 1.45, color: AppColors.inkMuted),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _importing ? null : _pickFile,
                  icon: const Icon(Icons.folder_open_rounded, size: 16),
                  label: const Text('Select file'),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.roseSoft,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: AppColors.rose.withValues(alpha: 0.18)),
              ),
              child: Text(_error!, style: const TextStyle(fontSize: 10.5, color: AppColors.rose)),
            ),
          ],
          if (_parsed.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Preview (${_parsed.length} valid rows)',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.inkSecondary),
            ),
            const SizedBox(height: 8),
            Container(
              constraints: const BoxConstraints(maxHeight: 240),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _parsed.take(12).length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final item = _parsed[index];
                  return ListTile(
                    dense: true,
                    visualDensity: VisualDensity.compact,
                    title: Text(item.materialName, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                    subtitle: Text('${item.category} · ${item.unitMetric.label}', style: const TextStyle(fontSize: 10)),
                    trailing: Text(Formatters.inr(item.unitCostInr), style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
