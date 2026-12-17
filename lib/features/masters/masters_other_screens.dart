import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../services/erp_services.dart';
import '../../widgets/ui_kit.dart';
import 'items_screen.dart';
import 'parties_screen.dart';

class MastersHubScreen extends ConsumerWidget {
  const MastersHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final items = [
      if (auth.can('party.view'))
        (
          title: 'Parties (Customers & Vendors)',
          icon: Icons.people_outline,
          page: const PartiesScreen(),
        ),
      if (auth.can('item.view'))
        (
          title: 'Items & Services',
          icon: Icons.inventory_2_outlined,
          page: const ItemsScreen(),
        ),
      if (auth.can('chart_of_accounts.view'))
        (
          title: 'Chart of Accounts',
          icon: Icons.account_tree_outlined,
          page: const SimpleMasterListScreen(
            title: 'Chart of Accounts',
            endpoint: '/chart-of-accounts',
            subtitleField: 'account_type',
          ),
        ),
      if (auth.can('godown.view'))
        (
          title: 'Godowns / Warehouses',
          icon: Icons.warehouse_outlined,
          page: const SimpleMasterListScreen(
            title: 'Godowns',
            endpoint: '/godowns',
            subtitleField: 'code',
            canCreate: true,
          ),
        ),
      if (auth.can('unit.view'))
        (
          title: 'Units of Measure',
          icon: Icons.straighten_outlined,
          page: SimpleMasterListScreen(
            title: 'Units of Measure',
            endpoint: '/units-of-measure',
            subtitleField: 'symbol',
            canCreate: auth.can('unit.create'),
            canEdit: auth.can('unit.edit'),
          ),
        ),
      if (auth.can('item_category.view'))
        (
          title: 'Item Categories',
          icon: Icons.category_outlined,
          page: const SimpleMasterListScreen(
            title: 'Item Categories',
            endpoint: '/item-categories',
            subtitleField: 'description',
            canCreate: true,
          ),
        ),
      if (auth.can('item_group.view'))
        (
          title: 'Item Groups',
          icon: Icons.workspaces_outline,
          page: const SimpleMasterListScreen(
            title: 'Item Groups',
            endpoint: '/item-groups',
            subtitleField: 'description',
            canCreate: true,
          ),
        ),
      if (auth.can('account_group.view'))
        (
          title: 'Account Groups',
          icon: Icons.folder_open_outlined,
          page: const SimpleMasterListScreen(
            title: 'Account Groups',
            endpoint: '/account-groups',
            subtitleField: 'nature',
          ),
        ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Masters')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) {
          final m = items[i];
          return Card(
            child: ListTile(
              leading: Icon(m.icon, color: AppColors.primary),
              title: Text(m.title,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => m.page),
              ),
            ),
          );
        },
      ),
    );
  }
}

class SimpleMasterListScreen extends StatefulWidget {
  final String title;
  final String endpoint;
  final String subtitleField;
  final bool canCreate;
  final bool canEdit;

  const SimpleMasterListScreen({
    super.key,
    required this.title,
    required this.endpoint,
    required this.subtitleField,
    this.canCreate = false,
    this.canEdit = false,
  });

  @override
  State<SimpleMasterListScreen> createState() => _SimpleMasterListScreenState();
}

class _SimpleMasterListScreenState extends State<SimpleMasterListScreen> {
  List<Map<String, dynamic>> _rows = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final rows = await ErpServices.list(widget.endpoint);
      if (mounted) setState(() => _rows = rows);
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openFormDialog({Map<String, dynamic>? existing}) async {
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final extraCtrl = TextEditingController(
      text: existing?[widget.subtitleField]?.toString() ?? '',
    );
    final isUnit = widget.endpoint == '/units-of-measure';
    var allowDecimal = existing?['allow_decimal'] == true;
    final isEdit = existing != null;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('${isEdit ? 'Edit' : 'New'} ${widget.title}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Name *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: extraCtrl,
                decoration: InputDecoration(
                    labelText: isUnit ? 'Symbol (e.g. PCS) *' : 'Code / Notes'),
              ),
              if (isUnit) ...[
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Allow Decimal Quantities'),
                  subtitle: const Text(
                    'Enable for KG, LTR, MTR. Disable for PCS, BOX.',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: allowDecimal,
                  onChanged: (v) => setDialogState(() => allowDecimal = v),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || nameCtrl.text.trim().isEmpty) return;
    if (isUnit && extraCtrl.text.trim().isEmpty) {
      if (mounted) {
        showErpSnack(context, 'Unit symbol is required.', isError: true);
      }
      return;
    }
    try {
      final payload = {
        'name': nameCtrl.text.trim(),
        if (isUnit) 'symbol': extraCtrl.text.trim().toUpperCase(),
        if (isUnit) 'allow_decimal': allowDecimal,
        if (!isUnit && extraCtrl.text.trim().isNotEmpty)
          widget.subtitleField: extraCtrl.text.trim(),
      };
      if (isEdit) {
        await ErpServices.put('${widget.endpoint}/${existing['id']}', payload);
      } else {
        await ErpServices.post(widget.endpoint, payload);
      }
      _load();
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isUnit = widget.endpoint == '/units-of-measure';
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      floatingActionButton: widget.canCreate
          ? FloatingActionButton(
              onPressed: () => _openFormDialog(),
              child: const Icon(Icons.add),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? EmptyStateView(
                  icon: Icons.folder_open_outlined,
                  title: 'No ${widget.title.toLowerCase()} yet',
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _rows.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final r = _rows[i];
                      final sub = r[widget.subtitleField]?.toString();
                      final subText = isUnit
                          ? '${sub ?? ''}${r['allow_decimal'] == true ? ' · Decimals Allowed' : ' · Whole Only'}'
                          : (sub != null && sub.isNotEmpty
                              ? ErpFormat.titleize(sub)
                              : null);
                      return Card(
                        child: ListTile(
                          title: Text(r['name']?.toString() ?? '—',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: subText != null && subText.isNotEmpty
                              ? Text(subText, style: const TextStyle(fontSize: 12))
                              : null,
                          trailing: widget.canEdit
                              ? IconButton(
                                  icon: const Icon(Icons.edit_outlined, size: 20),
                                  onPressed: () => _openFormDialog(existing: r),
                                )
                              : null,
                          onTap: widget.canEdit
                              ? () => _openFormDialog(existing: r)
                              : null,
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
