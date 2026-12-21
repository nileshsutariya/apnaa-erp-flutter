import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../services/erp_services.dart';
import '../../widgets/ui_kit.dart';

class SettingsHubScreen extends ConsumerWidget {
  const SettingsHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final company = auth.activeCompany;
    final fy = auth.activeFinancialYear;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings & Workspace')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    auth.user?['name']?.toString() ?? 'User',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    auth.user?['email']?.toString() ?? '',
                    style: const TextStyle(color: AppColors.ink500, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Active Company: ${company?['name'] ?? '—'}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    'Active Financial Year: ${fy?['code'] ?? '—'}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.business_outlined, color: AppColors.primary),
              title: const Text('Switch Company / Financial Year'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showWorkspaceSwitcherSheet(context, ref),
            ),
          ),
          const SizedBox(height: 8),
          if (auth.isOwner && company != null)
            Card(
              child: SwitchListTile(
                secondary: const Icon(Icons.layers_outlined,
                    color: AppColors.primary),
                title: const Text('Dual GST / Non-GST Billing Mode'),
                subtitle: const Text(
                  'Enable separate GST & Non-GST (Bill of Supply) series in one company',
                  style: TextStyle(fontSize: 12),
                ),
                value: auth.dualGstModeEnabled,
                onChanged: (val) async {
                  final rawSettings = company['settings'] is Map
                      ? Map<String, dynamic>.from(company['settings'] as Map)
                      : <String, dynamic>{};
                  rawSettings['enable_dual_gst_mode'] = val;
                  try {
                    final updated = await ErpServices.put(
                      '/companies/${company['id']}',
                      {'settings': rawSettings},
                    );
                    ref.read(authProvider.notifier).updateActiveCompany(
                      updated.isNotEmpty
                          ? updated
                          : {
                              ...company,
                              'settings': rawSettings,
                            },
                    );
                    if (context.mounted) {
                      showErpSnack(
                        context,
                        val
                            ? 'Dual GST / Non-GST mode enabled.'
                            : 'Dual GST / Non-GST mode disabled.',
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      showErpSnack(context, apiErrorMessage(e), isError: true);
                    }
                  }
                },
              ),
            ),
          const SizedBox(height: 8),
          if (auth.can('voucher_series.view'))
            Card(
              child: ListTile(
                leading: const Icon(Icons.format_list_numbered,
                    color: AppColors.primary),
                title: const Text('Voucher Series Prefixes'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const _VoucherSeriesScreen()),
                ),
              ),
            ),
          const SizedBox(height: 8),
          if (auth.isOwner)
            Card(
              child: ListTile(
                leading: const Icon(Icons.manage_accounts_outlined,
                    color: AppColors.primary),
                title: const Text('Team Users & Permissions'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const _TenantUsersScreen()),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.workspace_premium_outlined,
                  color: AppColors.amber700),
              title: const Text('Subscription & Plan'),
              subtitle: Text(
                'Status: ${ErpFormat.titleize(auth.subscriptionStatus?['status']?.toString() ?? 'active')}',
              ),
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.rose600),
            onPressed: () => ref.read(authProvider.notifier).logout(),
            icon: const Icon(Icons.logout),
            label: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}

Future<void> showWorkspaceSwitcherSheet(
    BuildContext context, WidgetRef ref) async {
  final auth = ref.read(authProvider);
  await showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.all(18),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Switch Company',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final c in auth.companies)
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                value: c['id'].toString(),
                groupValue: auth.activeCompanyId,
                title: Text(c['name']?.toString() ?? ''),
                onChanged: (v) async {
                  if (v == null) return;
                  Navigator.pop(ctx);
                  await ref.read(authProvider.notifier).selectCompany(v);
                },
              ),
            const Divider(),
            const SizedBox(height: 8),
            const Text('Switch Financial Year',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final f in auth.financialYears)
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                value: f['id'].toString(),
                groupValue: auth.activeFinancialYearId,
                title: Text(f['code']?.toString() ?? ''),
                subtitle: Text(
                  '${ErpFormat.date(f['start_date']?.toString())} – ${ErpFormat.date(f['end_date']?.toString())}',
                ),
                onChanged: (v) async {
                  if (v == null) return;
                  Navigator.pop(ctx);
                  await ref.read(authProvider.notifier).selectFinancialYear(v);
                },
              ),
          ],
        ),
      ),
    ),
  );
}

const List<({String type, String label, String group})> _kVoucherDocTypes = [
  // Sales
  (type: 'sales_quotation', label: 'Sales Quotation', group: 'Sales'),
  (type: 'sales_order', label: 'Sales Order', group: 'Sales'),
  (type: 'delivery_challan', label: 'Delivery Challan', group: 'Sales'),
  (type: 'sales_invoice', label: 'Sales Invoice', group: 'Sales'),
  (type: 'sales_return', label: 'Sales Return / Credit Note', group: 'Sales'),
  // Purchase
  (type: 'purchase_order', label: 'Purchase Order', group: 'Purchase'),
  (type: 'purchase_challan', label: 'Purchase Challan', group: 'Purchase'),
  (type: 'purchase_bill', label: 'Purchase Bill', group: 'Purchase'),
  (type: 'purchase_return', label: 'Purchase Return / Debit Note', group: 'Purchase'),
  // Finance & Vouchers
  (type: 'receipt', label: 'Receipt Voucher', group: 'Finance & Vouchers'),
  (type: 'payment', label: 'Payment Voucher', group: 'Finance & Vouchers'),
  (type: 'contra', label: 'Contra Voucher', group: 'Finance & Vouchers'),
  (type: 'journal', label: 'Journal Voucher', group: 'Finance & Vouchers'),
  (type: 'expense', label: 'Expense Voucher', group: 'Finance & Vouchers'),
  // Inventory & Stock
  (type: 'stock_transfer', label: 'Stock Transfer', group: 'Inventory & Stock'),
  (type: 'stock_adjustment', label: 'Stock Adjustment', group: 'Inventory & Stock'),
  (type: 'stock_journal', label: 'Stock Journal', group: 'Inventory & Stock'),
  // Manufacturing
  (type: 'production_voucher', label: 'Production Voucher', group: 'Manufacturing'),
  (type: 'job_work_order', label: 'Job Work Order', group: 'Manufacturing'),
  (type: 'job_work_receipt', label: 'Job Work Receipt', group: 'Manufacturing'),
  // Payroll
  (type: 'payroll_run', label: 'Payroll Run', group: 'Payroll'),
];

const List<String> _kVoucherGroups = [
  'Sales',
  'Purchase',
  'Finance & Vouchers',
  'Inventory & Stock',
  'Manufacturing',
  'Payroll',
];

const Set<String> _kGstCapableTypes = {
  'sales_invoice',
  'purchase_bill',
  'sales_return',
  'purchase_return',
};

class _VoucherSeriesScreen extends ConsumerStatefulWidget {
  const _VoucherSeriesScreen();

  @override
  ConsumerState<_VoucherSeriesScreen> createState() =>
      _VoucherSeriesScreenState();
}

class _VoucherSeriesScreenState extends ConsumerState<_VoucherSeriesScreen> {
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
      final rows = await ErpServices.list('/voucher-series', params: {
        'include_inactive': 1,
        'per_page': 100,
      });
      if (mounted) {
        setState(() {
          _rows = rows;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showErpSnack(context, apiErrorMessage(e), isError: true);
      }
    }
  }

  Future<void> _openCreateSheet() async {
    final dualEnabled = ref.read(authProvider).dualGstModeEnabled;
    final nameCtrl = TextEditingController();
    final prefixCtrl = TextEditingController();
    final suffixCtrl = TextEditingController();
    var selectedType = 'sales_invoice';
    var isGst = true;
    var includeInGst = true;
    var isDefault = false;
    var saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            18,
            18,
            MediaQuery.of(ctx).viewInsets.bottom + 18,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Add Voucher Series',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedType,
                  isExpanded: true,
                  decoration:
                      const InputDecoration(labelText: 'Document Type *'),
                  items: _kVoucherDocTypes
                      .map((d) => DropdownMenuItem(
                            value: d.type,
                            child: Text('${d.group} — ${d.label}',
                                overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) => setSheetState(
                      () => selectedType = v ?? 'sales_invoice'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Series Name *'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: prefixCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Prefix'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: suffixCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Suffix'),
                      ),
                    ),
                  ],
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Set as default series'),
                  value: isDefault,
                  onChanged: (v) => setSheetState(() => isDefault = v == true),
                ),
                if (dualEnabled && _kGstCapableTypes.contains(selectedType)) ...[
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Apply GST on this series'),
                    subtitle: const Text(
                      'Uncheck for Non-GST / Bill of Supply series',
                      style: TextStyle(fontSize: 11.5),
                    ),
                    value: isGst,
                    onChanged: (v) => setSheetState(() {
                      isGst = v == true;
                      includeInGst = isGst;
                    }),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Include in GST Reports'),
                    value: includeInGst,
                    onChanged: (v) =>
                        setSheetState(() => includeInGst = v == true),
                  ),
                ],
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (nameCtrl.text.trim().isEmpty) {
                            showErpSnack(context, 'Enter series name.',
                                isError: true);
                            return;
                          }
                          setSheetState(() => saving = true);
                          try {
                            await ErpServices.post('/voucher-series', {
                              'voucher_type': selectedType,
                              'name': nameCtrl.text.trim(),
                              'prefix': prefixCtrl.text.trim(),
                              'suffix': suffixCtrl.text.trim(),
                              'padding': 4,
                              'is_default': isDefault,
                              'is_active': true,
                              if (dualEnabled &&
                                  _kGstCapableTypes.contains(selectedType)) ...{
                                'is_gst': isGst,
                                'include_in_gst_reports': includeInGst,
                              },
                            });
                            if (ctx.mounted) Navigator.pop(ctx);
                            _load();
                            if (mounted) {
                              showErpSnack(context, 'Voucher series created.');
                            }
                          } catch (e) {
                            if (mounted) {
                              showErpSnack(context, apiErrorMessage(e),
                                  isError: true);
                            }
                          } finally {
                            setSheetState(() => saving = false);
                          }
                        },
                  child: Text(saving ? 'Saving…' : 'Create Series'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    nameCtrl.dispose();
    prefixCtrl.dispose();
    suffixCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dualEnabled = ref.watch(authProvider).dualGstModeEnabled;
    final metaByType = {for (final d in _kVoucherDocTypes) d.type: d};

    return Scaffold(
      appBar: AppBar(title: const Text('Voucher Series')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateSheet,
        icon: const Icon(Icons.add),
        label: const Text('Add Series'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                children: [
                  for (final groupName in _kVoucherGroups) ...[
                    Builder(
                      builder: (_) {
                        final groupRows = _rows
                            .where((r) =>
                                (metaByType[r['voucher_type']?.toString()]
                                        ?.group ??
                                    'Other') ==
                                groupName)
                            .toList();
                        if (groupRows.isEmpty) return const SizedBox.shrink();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
                              child: Text(
                                groupName.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                  color: AppColors.ink500,
                                ),
                              ),
                            ),
                            for (final s in groupRows)
                              Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  title: Text(
                                    '${s['name']} (${s['prefix'] ?? ''})',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700),
                                  ),
                                  subtitle: Text(
                                    metaByType[s['voucher_type']?.toString()]
                                            ?.label ??
                                        ErpFormat.titleize(
                                            s['voucher_type']?.toString()),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (dualEnabled &&
                                          _kGstCapableTypes.contains(
                                              s['voucher_type']?.toString()))
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(right: 6),
                                          child: StatusBadge(
                                            status: s['is_gst'] == false
                                                ? 'pending'
                                                : 'paid',
                                          ),
                                        ),
                                      if (s['is_default'] == true)
                                        const StatusBadge(status: 'active'),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _TenantUsersScreen extends StatefulWidget {
  const _TenantUsersScreen();

  @override
  State<_TenantUsersScreen> createState() => _TenantUsersScreenState();
}

class _TenantUsersScreenState extends State<_TenantUsersScreen> {
  List<Map<String, dynamic>> _rows = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    ErpServices.list('/tenant/users').then((r) {
      if (mounted) {
        setState(() {
          _rows = r;
          _loading = false;
        });
      }
    }).catchError((e) {
      if (mounted) {
        setState(() => _loading = false);
        showErpSnack(context, apiErrorMessage(e), isError: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Team Users')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _rows.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final u = _rows[i];
                return Card(
                  child: ListTile(
                    title: Text(u['name']?.toString() ?? '—',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(u['email']?.toString() ?? ''),
                    trailing: StatusBadge(
                        status: u['is_owner'] == true ? 'active' : 'user'),
                  ),
                );
              },
            ),
    );
  }
}
