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
          page: const SimpleMasterListScreen(
            title: 'Units of Measure',
            endpoint: '/units-of-measure',
            subtitleField: 'symbol',
            canCreate: true,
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

  const SimpleMasterListScreen({
    super.key,
    required this.title,
    required this.endpoint,
    required this.subtitleField,
    this.canCreate = false,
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

  Future<void> _createSimple() async {
    final nameCtrl = TextEditingController();
    final extraCtrl = TextEditingController();
    final isUnit = widget.endpoint == '/units-of-measure';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('New ${widget.title}'),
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
    );
    if (ok != true || nameCtrl.text.trim().isEmpty) return;
    try {
      await ErpServices.post(widget.endpoint, {
        'name': nameCtrl.text.trim(),
        if (isUnit) 'symbol': extraCtrl.text.trim().toUpperCase(),
        if (!isUnit && extraCtrl.text.trim().isNotEmpty)
          widget.subtitleField: extraCtrl.text.trim(),
      });
      _load();
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      floatingActionButton: widget.canCreate
          ? FloatingActionButton(
              onPressed: _createSimple,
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
                      return Card(
                        child: ListTile(
                          title: Text(r['name']?.toString() ?? '—',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: sub != null && sub.isNotEmpty
                              ? Text(ErpFormat.titleize(sub),
                                  style: const TextStyle(fontSize: 12))
                              : null,
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
