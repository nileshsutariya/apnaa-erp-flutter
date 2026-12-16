import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../services/erp_services.dart';
import '../../widgets/ui_kit.dart';

class ManufacturingHubScreen extends ConsumerWidget {
  const ManufacturingHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final items = [
      if (auth.can('bill_of_material.view'))
        (
          title: 'Bill of Materials (BOM)',
          subtitle: 'Recipes, component quantities & scrap %',
          icon: Icons.account_tree_outlined,
          endpoint: '/bill-of-materials',
          postable: false,
        ),
      if (auth.can('production_voucher.view'))
        (
          title: 'Production Vouchers',
          subtitle: 'Convert raw materials into finished goods',
          icon: Icons.precision_manufacturing_outlined,
          endpoint: '/production-vouchers',
          postable: true,
        ),
      if (auth.can('job_work.view'))
        (
          title: 'Job Work Orders',
          subtitle: 'Issue raw materials to job workers',
          icon: Icons.engineering_outlined,
          endpoint: '/job-work-orders',
          postable: true,
        ),
      if (auth.can('job_work.view'))
        (
          title: 'Job Work Receipts',
          subtitle: 'Receive processed goods & apportion job charges',
          icon: Icons.assignment_turned_in_outlined,
          endpoint: '/job-work-receipts',
          postable: true,
        ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Manufacturing & Job Work')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final m = items[i];
          return Card(
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              leading: Icon(m.icon, color: AppColors.primary),
              title: Text(m.title,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(m.subtitle, style: const TextStyle(fontSize: 12.5)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => _ManufacturingListScreen(
                    title: m.title,
                    endpoint: m.endpoint,
                    postable: m.postable,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ManufacturingListScreen extends StatefulWidget {
  final String title;
  final String endpoint;
  final bool postable;

  const _ManufacturingListScreen({
    required this.title,
    required this.endpoint,
    required this.postable,
  });

  @override
  State<_ManufacturingListScreen> createState() =>
      _ManufacturingListScreenState();
}

class _ManufacturingListScreenState extends State<_ManufacturingListScreen> {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? EmptyStateView(
                  icon: Icons.precision_manufacturing_outlined,
                  title: 'No records in ${widget.title}',
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _rows.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final r = _rows[i];
                      final title = r['doc_no']?.toString() ??
                          r['name']?.toString() ??
                          '—';
                      final status = r['status']?.toString() ?? 'active';
                      return Card(
                        child: ListTile(
                          title: Text(title,
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            r['doc_date'] != null
                                ? ErpFormat.date(r['doc_date'].toString())
                                : (r['finished_item']?['name']?.toString() ??
                                    ''),
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: widget.postable && status == 'draft'
                              ? TextButton(
                                  onPressed: () async {
                                    try {
                                      await ErpServices.post(
                                          '${widget.endpoint}/${r['id']}/post');
                                      _load();
                                      if (mounted) {
                                        showErpSnack(context, 'Posted.');
                                      }
                                    } catch (e) {
                                      if (mounted) {
                                        showErpSnack(context, apiErrorMessage(e),
                                            isError: true);
                                      }
                                    }
                                  },
                                  child: const Text('Post'),
                                )
                              : StatusBadge(status: status),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
