import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/a4_pdf_builder.dart';
import '../../core/utils/formatters.dart';
import '../../core/validators/erp_validators.dart';
import '../../providers/auth_provider.dart';
import '../../services/erp_services.dart';
import '../../services/master_pickers.dart';
import '../../widgets/async_picker_field.dart';
import '../../widgets/line_items_editor.dart';
import '../../widgets/quick_create_sheets.dart';
import '../../widgets/ui_kit.dart';
import 'purchase_bill_form_screen.dart';
import 'purchase_challans_screen.dart';

class PurchaseHubScreen extends ConsumerWidget {
  const PurchaseHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final cards = [
      if (auth.can('purchase_bill.view'))
        (
          title: 'Purchase Bills',
          subtitle: 'Vendor invoices, inward batch/expiry/serial & RCM',
          icon: Icons.shopping_bag_outlined,
          color: AppColors.primary,
          bg: AppColors.primarySoft,
          page: const PurchaseBillsScreen(),
        ),
      if (auth.can('purchase_order.view'))
        (
          title: 'Purchase Orders',
          subtitle: 'Confirm POs & convert to Purchase Bill',
          icon: Icons.work_outline,
          color: AppColors.indigo600,
          bg: AppColors.indigo50,
          page: const PurchaseOrdersScreen(),
        ),
      if (auth.can('purchase_challan.view'))
        (
          title: 'Purchase Challans (Stock IN)',
          subtitle: 'Receive inward stock & serials before billing',
          icon: Icons.move_to_inbox_outlined,
          color: AppColors.emerald600,
          bg: AppColors.emerald50,
          page: const PurchaseChallansScreen(),
        ),
      if (auth.can('purchase_return.view'))
        (
          title: 'Purchase Returns (Debit Notes)',
          subtitle: 'Return stock to vendor & reverse input GST',
          icon: Icons.keyboard_return_rounded,
          color: AppColors.rose600,
          bg: AppColors.rose50,
          page: const PurchaseReturnsScreen(),
        ),
    ];

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: cards.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final c = cards[i];
        return Card(
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(c.icon, color: c.color),
            ),
            title: Text(c.title,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(c.subtitle, style: const TextStyle(fontSize: 12.5)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => c.page),
            ),
          ),
        );
      },
    );
  }
}

// ==================== PURCHASE BILLS ====================

class PurchaseBillsScreen extends ConsumerStatefulWidget {
  const PurchaseBillsScreen({super.key});

  @override
  ConsumerState<PurchaseBillsScreen> createState() =>
      _PurchaseBillsScreenState();
}

class _PurchaseBillsScreenState extends ConsumerState<PurchaseBillsScreen> {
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
      final rows = await ErpServices.list('/purchase-bills');
      if (mounted) setState(() => _rows = rows);
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Purchase Bills')),
      floatingActionButton: auth.can('purchase_bill.create')
          ? FloatingActionButton.extended(
              onPressed: () async {
                final ok = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const PurchaseBillFormScreen()),
                );
                if (ok == true) _load();
              },
              icon: const Icon(Icons.add),
              label: const Text('New Bill'),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? const EmptyStateView(
                  icon: Icons.shopping_bag_outlined,
                  title: 'No purchase bills yet',
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                    itemCount: _rows.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final r = _rows[i];
                      return Card(
                        child: ListTile(
                          onTap: () => _openDetail(r['id'].toString()),
                          title: Row(
                            children: [
                              Text(r['doc_no']?.toString() ?? '—',
                                  style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.w700)),
                              const Spacer(),
                              Text(
                                ErpFormat.currency(
                                    ErpFormat.toDouble(r['grand_total'])),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                          subtitle: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${r['party']?['name'] ?? 'Vendor'} • Inv: ${r['supplier_invoice_no'] ?? '—'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              StatusBadge(
                                  status: r['status']?.toString() ?? 'draft'),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  Future<void> _openDetail(String id) async {
    try {
      final doc = await ErpServices.get('/purchase-bills/$id');
      if (!mounted) return;
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(doc['doc_no']?.toString() ?? '',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.print_outlined),
                    onPressed: () => A4PdfBuilder.printDocument(
                      title: 'Purchase Bill',
                      doc: doc,
                      company: ref.read(authProvider).activeCompany,
                    ),
                  ),
                  StatusBadge(status: doc['status']?.toString() ?? 'draft'),
                ],
              ),
              const SizedBox(height: 8),
              Text('Vendor: ${doc['party']?['name'] ?? '—'}'),
              Text('Vendor Inv #: ${doc['supplier_invoice_no'] ?? '—'}'),
              Text(
                'Grand Total: ${ErpFormat.currency(ErpFormat.toDouble(doc['grand_total']))}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              if (doc['status'] == 'draft') ...[
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          final ok = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  PurchaseBillFormScreen(existing: doc),
                            ),
                          );
                          if (ok == true) _load();
                        },
                        child: const Text('Edit'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          try {
                            await ErpServices.post('/purchase-bills/$id/post');
                            if (ctx.mounted) Navigator.pop(ctx);
                            _load();
                            if (mounted) {
                              showErpSnack(context, 'Purchase bill posted!');
                            }
                          } catch (e) {
                            if (mounted) {
                              showErpSnack(context, apiErrorMessage(e),
                                  isError: true);
                            }
                          }
                        },
                        child: const Text('Post Bill'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    }
  }
}

// ==================== PURCHASE ORDERS ====================

class PurchaseOrdersScreen extends ConsumerStatefulWidget {
  const PurchaseOrdersScreen({super.key});

  @override
  ConsumerState<PurchaseOrdersScreen> createState() =>
      _PurchaseOrdersScreenState();
}

class _PurchaseOrdersScreenState extends ConsumerState<PurchaseOrdersScreen> {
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
      final rows = await ErpServices.list('/purchase-orders');
      if (mounted) setState(() => _rows = rows);
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Purchase Orders')),
      floatingActionButton: auth.can('purchase_order.create')
          ? FloatingActionButton.extended(
              onPressed: () async {
                final ok = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const _PurchaseOrderFormScreen()),
                );
                if (ok == true) _load();
              },
              icon: const Icon(Icons.add),
              label: const Text('New PO'),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? const EmptyStateView(
                  icon: Icons.work_outline,
                  title: 'No purchase orders yet',
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                    itemCount: _rows.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final r = _rows[i];
                      return Card(
                        child: ListTile(
                          onTap: () => _openDetail(r['id'].toString()),
                          title: Row(
                            children: [
                              Text(r['doc_no']?.toString() ?? '—',
                                  style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.w700)),
                              const Spacer(),
                              Text(ErpFormat.currency(
                                  ErpFormat.toDouble(r['grand_total']))),
                            ],
                          ),
                          subtitle: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${r['party']?['name'] ?? 'Vendor'} • ${ErpFormat.date(r['doc_date']?.toString())}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              StatusBadge(
                                  status: r['status']?.toString() ?? 'draft'),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  Future<void> _openDetail(String id) async {
    try {
      final doc = await ErpServices.get('/purchase-orders/$id');
      if (!mounted) return;
      await showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(doc['doc_no']?.toString() ?? '',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.print_outlined),
                    onPressed: () => A4PdfBuilder.printDocument(
                      title: 'Purchase Order',
                      doc: doc,
                      company: ref.read(authProvider).activeCompany,
                    ),
                  ),
                  StatusBadge(status: doc['status']?.toString() ?? 'draft'),
                ],
              ),
              const SizedBox(height: 8),
              Text('Vendor: ${doc['party']?['name'] ?? '—'}'),
              Text(
                'Total: ${ErpFormat.currency(ErpFormat.toDouble(doc['grand_total']))}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              if (doc['status'] == 'draft')
                ElevatedButton(
                  onPressed: () async {
                    try {
                      await ErpServices.post('/purchase-orders/$id/confirm');
                      if (ctx.mounted) Navigator.pop(ctx);
                      _load();
                      if (mounted) showErpSnack(context, 'Purchase order confirmed.');
                    } catch (e) {
                      if (mounted) {
                        showErpSnack(context, apiErrorMessage(e), isError: true);
                      }
                    }
                  },
                  child: const Text('Confirm PO'),
                ),
              if (doc['status'] == 'confirmed')
                ElevatedButton(
                  onPressed: () async {
                    try {
                      final prefill =
                          await ErpServices.get('/purchase-orders/$id/prefill-bill');
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (!mounted) return;
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              PurchaseBillFormScreen(prefill: prefill),
                        ),
                      );
                      _load();
                    } catch (e) {
                      if (mounted) {
                        showErpSnack(context, apiErrorMessage(e), isError: true);
                      }
                    }
                  },
                  child: const Text('Convert to Purchase Bill'),
                ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    }
  }
}

class _PurchaseOrderFormScreen extends ConsumerStatefulWidget {
  const _PurchaseOrderFormScreen();

  @override
  ConsumerState<_PurchaseOrderFormScreen> createState() =>
      _PurchaseOrderFormScreenState();
}

class _PurchaseOrderFormScreenState
    extends ConsumerState<_PurchaseOrderFormScreen> {
  final _formKey = GlobalKey<FormState>();
  String _seriesId = '';
  List<Map<String, dynamic>> _seriesList = const [];
  late String _docDate;
  String _partyId = '';
  String _partyLabel = '';
  final List<LineDraft> _lines = [LineDraft()];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _docDate = ref.read(authProvider).defaultDocDate;
    ErpServices.list('/voucher-series',
            params: {'voucher_type': 'purchase_order'})
        .then((s) {
      if (mounted && s.isNotEmpty) {
        setState(() {
          _seriesList = s;
          _seriesId = s.first['id'].toString();
        });
      }
    }).catchError((_) {});
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final fy = ref.read(authProvider).activeFinancialYear;
    final dateErr = ErpValidators.validateDocDateInFy(
      docDate: _docDate,
      fyStartIso: fy?['start_date']?.toString(),
      fyEndIso: fy?['end_date']?.toString(),
    );
    if (dateErr != null) {
      showErpSnack(context, dateErr, isError: true);
      return;
    }
    final active = _lines.where((l) => l.itemId.isNotEmpty).toList();
    final lineErr = ErpValidators.validateDocumentLines(
      active.map((l) => l.toValidatorInput()).toList(),
      requireRate: true,
      requireSerials: false,
    );
    if (lineErr != null) {
      showErpSnack(context, lineErr, isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await ErpServices.post('/purchase-orders', {
        'voucher_series_id': _seriesId,
        'doc_date': _docDate,
        'party_id': _partyId,
        'items': active.map((l) => l.toPayload(includePricing: true)).toList(),
      });
      if (mounted) {
        showErpSnack(context, 'Purchase order created.');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fy = ref.watch(authProvider).activeFinancialYear;
    return Scaffold(
      appBar: AppBar(title: const Text('New Purchase Order')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    DropdownButtonFormField<String>(
                      value: _seriesList.any((s) => s['id'].toString() == _seriesId)
                          ? _seriesId
                          : null,
                      decoration: const InputDecoration(labelText: 'Voucher Series *'),
                      items: _seriesList
                          .map((s) => DropdownMenuItem(
                                value: s['id'].toString(),
                                child: Text('${s['name']} (${s['prefix']})'),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _seriesId = v ?? ''),
                    ),
                    const SizedBox(height: 12),
                    DatePickerField(
                      label: 'PO Date *',
                      value: _docDate,
                      minDate: ErpFormat.toLocalYmd(fy?['start_date']?.toString()),
                      maxDate: ErpFormat.toLocalYmd(fy?['end_date']?.toString()),
                      onChanged: (d) => setState(() => _docDate = d),
                    ),
                    const SizedBox(height: 12),
                    AsyncPickerField(
                      label: 'Vendor *',
                      valueId: _partyId,
                      valueLabel: _partyLabel,
                      fetchOptions: MasterPickers.vendors,
                      quickCreateLabel: 'New Vendor',
                      onQuickCreate: () =>
                          QuickCreateSheets.party(context, defaultType: 'vendor'),
                      onSelected: (opt) => setState(() {
                        _partyId = opt.id;
                        _partyLabel = opt.label;
                      }),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            LineItemsEditor(
              lines: _lines,
              mode: 'order',
              isPurchase: true,
              showBatchAndSerial: false,
              onChanged: () => setState(() {}),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: ElevatedButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Create Purchase Order'),
          ),
        ),
      ),
    );
  }
}

// ==================== PURCHASE RETURNS (DEBIT NOTES) ====================

class PurchaseReturnsScreen extends ConsumerStatefulWidget {
  const PurchaseReturnsScreen({super.key});

  @override
  ConsumerState<PurchaseReturnsScreen> createState() =>
      _PurchaseReturnsScreenState();
}

class _PurchaseReturnsScreenState extends ConsumerState<PurchaseReturnsScreen> {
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
      final rows = await ErpServices.list('/purchase-returns');
      if (mounted) setState(() => _rows = rows);
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Purchase Returns (Debit Notes)')),
      floatingActionButton: auth.can('purchase_return.create')
          ? FloatingActionButton.extended(
              onPressed: () async {
                final ok = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const _PurchaseReturnFormScreen()),
                );
                if (ok == true) _load();
              },
              icon: const Icon(Icons.add),
              label: const Text('New Debit Note'),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? const EmptyStateView(
                  icon: Icons.keyboard_return_rounded,
                  title: 'No purchase returns yet',
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                    itemCount: _rows.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final r = _rows[i];
                      return Card(
                        child: ListTile(
                          onTap: () => _openDetail(r['id'].toString()),
                          title: Row(
                            children: [
                              Text(r['doc_no']?.toString() ?? '—',
                                  style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.w700)),
                              const Spacer(),
                              Text(ErpFormat.currency(
                                  ErpFormat.toDouble(r['grand_total']))),
                            ],
                          ),
                          subtitle: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${r['party']?['name'] ?? 'Vendor'} • ${ErpFormat.date(r['doc_date']?.toString())}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              StatusBadge(
                                  status: r['status']?.toString() ?? 'draft'),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  Future<void> _openDetail(String id) async {
    try {
      final doc = await ErpServices.get('/purchase-returns/$id');
      if (!mounted) return;
      await showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(doc['doc_no']?.toString() ?? '',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.print_outlined),
                    onPressed: () => A4PdfBuilder.printDocument(
                      title: 'Debit Note',
                      doc: doc,
                      company: ref.read(authProvider).activeCompany,
                    ),
                  ),
                  StatusBadge(status: doc['status']?.toString() ?? 'draft'),
                ],
              ),
              const SizedBox(height: 8),
              Text('Vendor: ${doc['party']?['name'] ?? '—'}'),
              Text(
                'Total: ${ErpFormat.currency(ErpFormat.toDouble(doc['grand_total']))}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              if (doc['status'] == 'draft')
                ElevatedButton(
                  onPressed: () async {
                    try {
                      await ErpServices.post('/purchase-returns/$id/post');
                      if (ctx.mounted) Navigator.pop(ctx);
                      _load();
                      if (mounted) {
                        showErpSnack(context, 'Purchase return posted.');
                      }
                    } catch (e) {
                      if (mounted) {
                        showErpSnack(context, apiErrorMessage(e), isError: true);
                      }
                    }
                  },
                  child: const Text('Post Debit Note'),
                ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    }
  }
}

class _PurchaseReturnFormScreen extends ConsumerStatefulWidget {
  const _PurchaseReturnFormScreen();

  @override
  ConsumerState<_PurchaseReturnFormScreen> createState() =>
      _PurchaseReturnFormScreenState();
}

class _PurchaseReturnFormScreenState
    extends ConsumerState<_PurchaseReturnFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reasonCtrl = TextEditingController(text: 'Purchase Return');
  late String _docDate;
  String _seriesId = '';
  String _partyId = '';
  String _partyLabel = '';
  String _godownId = '';
  String _godownLabel = '';
  String _purchaseBillId = '';
  String _purchaseBillLabel = '';
  List<LineDraft> _lines = [LineDraft()];
  bool _saving = false;
  bool _loadingBill = false;

  @override
  void initState() {
    super.initState();
    _docDate = ref.read(authProvider).defaultDocDate;
    ErpServices.list('/voucher-series',
            params: {'voucher_type': 'purchase_return'})
        .then((s) {
      if (mounted && s.isNotEmpty) {
        setState(() => _seriesId = s.first['id'].toString());
      }
    }).catchError((_) {});
    ErpServices.list('/godowns').then((g) {
      if (mounted && g.isNotEmpty) {
        setState(() {
          _godownId = g.first['id'].toString();
          _godownLabel = g.first['name']?.toString() ?? '';
        });
      }
    }).catchError((_) {});
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final fy = ref.read(authProvider).activeFinancialYear;
    final dateErr = ErpValidators.validateDocDateInFy(
      docDate: _docDate,
      fyStartIso: fy?['start_date']?.toString(),
      fyEndIso: fy?['end_date']?.toString(),
    );
    if (dateErr != null) {
      showErpSnack(context, dateErr, isError: true);
      return;
    }
    final active = _lines.where((l) => l.itemId.isNotEmpty).toList();
    final lineErr = ErpValidators.validateDocumentLines(
      active.map((l) => l.toValidatorInput()).toList(),
      requireRate: true,
      isInward: false,
      requireSerials: true,
    );
    if (lineErr != null) {
      showErpSnack(context, lineErr, isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await ErpServices.post('/purchase-returns', {
        if (_seriesId.isNotEmpty) 'voucher_series_id': _seriesId,
        'doc_date': _docDate,
        'party_id': _partyId,
        if (_purchaseBillId.isNotEmpty) 'purchase_bill_id': _purchaseBillId,
        'godown_id': _godownId,
        'return_reason': _reasonCtrl.text.trim(),
        'items': active
            .map((l) => l.toPayload(godownId: _godownId, includePricing: true))
            .toList(),
      });
      if (mounted) {
        showErpSnack(context, 'Purchase return created.');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fy = ref.watch(authProvider).activeFinancialYear;
    return Scaffold(
      appBar: AppBar(title: const Text('New Purchase Return')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    DatePickerField(
                      label: 'Return Date *',
                      value: _docDate,
                      minDate: ErpFormat.toLocalYmd(fy?['start_date']?.toString()),
                      maxDate: ErpFormat.toLocalYmd(fy?['end_date']?.toString()),
                      onChanged: (d) => setState(() => _docDate = d),
                    ),
                    const SizedBox(height: 12),
                    AsyncPickerField(
                      label: 'Vendor *',
                      valueId: _partyId,
                      valueLabel: _partyLabel,
                      fetchOptions: MasterPickers.vendors,
                      onSelected: (opt) => setState(() {
                        _partyId = opt.id;
                        _partyLabel = opt.label;
                        _purchaseBillId = '';
                        _purchaseBillLabel = '';
                      }),
                    ),
                    const SizedBox(height: 12),
                    AsyncPickerField(
                      label: 'Linked Purchase Bill (Optional)',
                      valueId: _purchaseBillId,
                      valueLabel: _purchaseBillLabel,
                      fetchOptions: (q) => MasterPickers.purchaseBills(
                        q,
                        partyId: _partyId.isNotEmpty ? _partyId : null,
                      ),
                      onSelected: (opt) async {
                        setState(() {
                          _purchaseBillId = opt.id;
                          _purchaseBillLabel = opt.label;
                          _loadingBill = true;
                        });
                        try {
                          final data = await ErpServices.get(
                            '/purchase-returns/prefill-from-bill/${opt.id}',
                          );
                          if (!mounted) return;
                          final pb = data['purchase_bill'] is Map
                              ? data['purchase_bill'] as Map
                              : const {};
                          final items = data['items'] is List
                              ? data['items'] as List
                              : const [];
                          setState(() {
                            if (_partyId.isEmpty &&
                                pb['party_id'] != null) {
                              _partyId = pb['party_id'].toString();
                              _partyLabel =
                                  pb['party_label']?.toString() ??
                                      pb['party_name']?.toString() ??
                                      '';
                            }
                            if (pb['godown_id'] != null) {
                              _godownId = pb['godown_id'].toString();
                              _godownLabel =
                                  pb['godown_label']?.toString() ??
                                      pb['godown_name']?.toString() ??
                                      _godownLabel;
                            }
                            if (items.isNotEmpty) {
                              _lines = items.map((raw) {
                                final i = raw as Map;
                                return LineDraft(
                                  purchaseBillItemId:
                                      i['purchase_bill_item_id']?.toString(),
                                  itemId: i['item_id']?.toString() ?? '',
                                  itemLabel: i['item_label']?.toString() ??
                                      i['item_name']?.toString() ??
                                      '',
                                  unitId: i['unit_id']?.toString() ?? '',
                                  unitLabel: i['unit_label']?.toString() ?? '',
                                  unitAllowDecimal:
                                      i.containsKey('unit_allow_decimal')
                                          ? i['unit_allow_decimal'] == true
                                          : true,
                                  quantityText:
                                      (i['quantity'] ?? 1).toString(),
                                  rateText: (i['rate'] ?? 0).toString(),
                                  discountText:
                                      (i['discount_percent'] ?? 0).toString(),
                                  gstText: (i['gst_rate'] ?? 0).toString(),
                                  batchNo: i['batch_no']?.toString() ?? '',
                                  mfgDate: i['mfg_date']?.toString() ?? '',
                                  expiryDate:
                                      i['expiry_date']?.toString() ?? '',
                                  serialNumbers: i['serial_numbers'] is List
                                      ? (i['serial_numbers'] as List)
                                          .map((e) => e.toString())
                                          .toList()
                                      : <String>[],
                                  trackBatch: i['track_batch'] == true,
                                  trackSerial: i['track_serial'] == true,
                                  trackExpiry: i['track_expiry'] == true,
                                  stockManagementType:
                                      i['stock_management_type']?.toString() ??
                                          'normal',
                                  shelfLifeDays: i['shelf_life_days'] as int?,
                                );
                              }).toList();
                            }
                          });
                          showErpSnack(context, 'Loaded items from bill.');
                        } catch (e) {
                          if (mounted) {
                            showErpSnack(
                              context,
                              apiErrorMessage(e),
                              isError: true,
                            );
                          }
                        } finally {
                          if (mounted) setState(() => _loadingBill = false);
                        }
                      },
                    ),
                    if (_loadingBill) ...[
                      const SizedBox(height: 8),
                      const LinearProgressIndicator(),
                    ],
                    const SizedBox(height: 12),
                    AsyncPickerField(
                      label: 'Dispatch Godown *',
                      valueId: _godownId,
                      valueLabel: _godownLabel,
                      fetchOptions: MasterPickers.godowns,
                      onSelected: (opt) => setState(() {
                        _godownId = opt.id;
                        _godownLabel = opt.label;
                      }),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _reasonCtrl,
                      decoration: const InputDecoration(labelText: 'Return Reason *'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Reason is required.'
                          : null,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            LineItemsEditor(
              lines: _lines,
              mode: 'outward',
              isPurchase: true,
              defaultGodownId: _godownId,
              defaultGodownLabel: _godownLabel,
              onChanged: () => setState(() {}),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: ElevatedButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Create Purchase Return'),
          ),
        ),
      ),
    );
  }
}
