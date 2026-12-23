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

class PurchaseChallansScreen extends ConsumerStatefulWidget {
  const PurchaseChallansScreen({super.key});

  @override
  ConsumerState<PurchaseChallansScreen> createState() =>
      _PurchaseChallansScreenState();
}

class _PurchaseChallansScreenState
    extends ConsumerState<PurchaseChallansScreen> {
  List<Map<String, dynamic>> _rows = const [];
  bool _loading = true;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final rows = await ErpServices.list('/purchase-challans');
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showErpSnack(context, apiErrorMessage(e), isError: true);
    }
  }

  Future<void> _openForm([Map<String, dynamic>? existing]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PurchaseChallanFormScreen(existing: existing),
      ),
    );
    if (saved == true) _load();
  }

  Future<void> _openDetail(String id) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PurchaseChallanDetailScreen(id: id),
      ),
    );
    if (changed == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final filtered = _rows.where((r) {
      if (_search.isEmpty) return true;
      final q = _search.toLowerCase();
      return (r['doc_no']?.toString().toLowerCase().contains(q) ?? false) ||
          (r['challan_purpose']?.toString().toLowerCase().contains(q) ?? false);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Purchase Challans (Stock IN)')),
      floatingActionButton: auth.can('purchase_challan.create')
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add),
              label: const Text('New Challan'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search challan # or purpose…',
                prefixIcon: Icon(Icons.search, size: 18),
              ),
              onChanged: (v) => setState(() => _search = v.trim()),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? EmptyStateView(
                        icon: Icons.move_to_inbox_outlined,
                        title: 'No purchase challans found',
                        actionLabel: auth.can('purchase_challan.create')
                            ? 'Create Challan'
                            : null,
                        onAction: auth.can('purchase_challan.create')
                            ? () => _openForm()
                            : null,
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 88),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final r = filtered[i];
                            return Card(
                              child: ListTile(
                                onTap: () => _openDetail(r['id'].toString()),
                                title: Text(
                                  r['doc_no']?.toString() ?? '—',
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  '${ErpFormat.date(r['doc_date']?.toString())} • ${ErpFormat.titleize(r['challan_purpose']?.toString())}',
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                                trailing: StatusBadge(
                                  status: r['status']?.toString() ?? 'draft',
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class PurchaseChallanDetailScreen extends ConsumerStatefulWidget {
  final String id;
  const PurchaseChallanDetailScreen({super.key, required this.id});

  @override
  ConsumerState<PurchaseChallanDetailScreen> createState() =>
      _PurchaseChallanDetailScreenState();
}

class _PurchaseChallanDetailScreenState
    extends ConsumerState<PurchaseChallanDetailScreen> {
  Map<String, dynamic>? _doc;
  bool _loading = true;
  bool _busy = false;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final doc = await ErpServices.get('/purchase-challans/${widget.id}');
      if (!mounted) return;
      setState(() {
        _doc = doc;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showErpSnack(context, apiErrorMessage(e), isError: true);
    }
  }

  Future<void> _postReceipt() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Post Purchase Challan',
      message: 'This will add inward stock (and serial numbers) into the selected godown.',
      confirmLabel: 'Post Stock IN',
    );
    if (!ok) return;
    setState(() => _busy = true);
    try {
      await ErpServices.post('/purchase-challans/${widget.id}/post');
      _dirty = true;
      await _load();
      if (mounted) {
        showErpSnack(context, 'Purchase challan posted — stock received.');
      }
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Challan',
      message: 'Delete draft purchase challan ${_doc?['doc_no']}?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!ok) return;
    setState(() => _busy = true);
    try {
      await ErpServices.delete('/purchase-challans/${widget.id}');
      if (mounted) {
        showErpSnack(context, 'Purchase challan deleted.');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final isDraft = _doc?['status'] == 'draft';
    final items = (_doc?['items'] is List) ? _doc!['items'] as List : const [];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _dirty);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_doc?['doc_no']?.toString() ?? 'Purchase Challan'),
          actions: [
            if (_doc != null)
              IconButton(
                tooltip: 'Print / Share A4 PDF',
                icon: const Icon(Icons.print_outlined),
                onPressed: () => A4PdfBuilder.printDocument(
                  title: 'Purchase Challan',
                  doc: _doc!,
                  company: auth.activeCompany,
                  showTotals: false,
                ),
              ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _doc == null
                ? const EmptyStateView(
                    icon: Icons.error_outline,
                    title: 'Challan not found',
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Row(
                        children: [
                          StatusBadge(
                              status: _doc!['status']?.toString() ?? 'draft'),
                          const Spacer(),
                          Text(
                            ErpFormat.date(_doc!['doc_date']?.toString()),
                            style: const TextStyle(color: AppColors.ink500),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DetailInfoCard(
                        title: 'RECEIPT DETAILS',
                        rows: [
                          (
                            label: 'Vendor / Supplier',
                            value: _doc!['party']?['name']?.toString() ?? '—',
                          ),
                          (
                            label: 'Godown',
                            value: _doc!['godown']?['name']?.toString() ?? '—',
                          ),
                          (
                            label: 'Purpose',
                            value: ErpFormat.titleize(
                              _doc!['challan_purpose']?.toString(),
                            ),
                          ),
                          if ((_doc!['notes']?.toString() ?? '').isNotEmpty)
                            (label: 'Notes', value: _doc!['notes'].toString()),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ITEMS (${items.length})',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              for (final l in items) ...[
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 6),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              l['item']?['name']?.toString() ??
                                                  'Item',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            '${l['quantity']} ${l['unit']?['symbol'] ?? ''}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (l['serial_numbers'] is List &&
                                          (l['serial_numbers'] as List)
                                              .isNotEmpty)
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(top: 4),
                                          child: Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            children: (l['serial_numbers']
                                                    as List)
                                                .map(
                                                  (s) => Chip(
                                                    label: Text(
                                                      s.toString(),
                                                      style: const TextStyle(
                                                        fontFamily: 'monospace',
                                                        fontSize: 11,
                                                      ),
                                                    ),
                                                    visualDensity:
                                                        VisualDensity.compact,
                                                  ),
                                                )
                                                .toList(),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const Divider(),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (isDraft) ...[
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            if (auth.can('purchase_challan.edit'))
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _busy
                                      ? null
                                      : () async {
                                          final res =
                                              await Navigator.push<bool>(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  PurchaseChallanFormScreen(
                                                existing: _doc,
                                              ),
                                            ),
                                          );
                                          if (res == true) {
                                            _dirty = true;
                                            _load();
                                          }
                                        },
                                  icon:
                                      const Icon(Icons.edit_outlined, size: 18),
                                  label: const Text('Edit'),
                                ),
                              ),
                            if (auth.can('purchase_challan.delete')) ...[
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.rose600,
                                  ),
                                  onPressed: _busy ? null : _delete,
                                  icon: const Icon(Icons.delete_outline,
                                      size: 18),
                                  label: const Text('Delete'),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (auth.can('purchase_challan.post')) ...[
                          const SizedBox(height: 10),
                          ElevatedButton.icon(
                            onPressed: _busy ? null : _postReceipt,
                            icon: const Icon(Icons.check_circle_outline),
                            label: const Text('Post Stock IN'),
                          ),
                        ],
                      ],
                    ],
                  ),
      ),
    );
  }
}

class PurchaseChallanFormScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic>? existing;
  const PurchaseChallanFormScreen({super.key, this.existing});

  @override
  ConsumerState<PurchaseChallanFormScreen> createState() =>
      _PurchaseChallanFormScreenState();
}

class _PurchaseChallanFormScreenState
    extends ConsumerState<PurchaseChallanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _notesCtrl = TextEditingController();
  List<Map<String, dynamic>> _seriesList = const [];
  String _seriesId = '';
  late String _docDate;
  String _partyId = '';
  String _partyLabel = '';
  String _godownId = '';
  String _godownLabel = '';
  String _purpose = 'pre_bill_receipt';
  late List<LineDraft> _lines;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authProvider);
    final ex = widget.existing;
    _docDate = ex?['doc_date'] != null
        ? ex!['doc_date'].toString().substring(0, 10)
        : auth.defaultDocDate;
    _seriesId = ex?['voucher_series_id']?.toString() ?? '';
    _partyId = ex?['party_id']?.toString() ?? '';
    _partyLabel = ex?['party']?['name']?.toString() ?? '';
    _godownId = ex?['godown_id']?.toString() ?? '';
    _godownLabel = ex?['godown']?['name']?.toString() ?? '';
    _purpose = ex?['challan_purpose']?.toString() ?? 'pre_bill_receipt';
    _notesCtrl.text = ex?['notes']?.toString() ?? '';

    if (ex != null && ex['items'] is List && (ex['items'] as List).isNotEmpty) {
      _lines = (ex['items'] as List).map((raw) {
        final l = raw as Map;
        final item = l['item'] is Map ? l['item'] as Map : const {};
        final unit = l['unit'] is Map ? l['unit'] as Map : const {};
        final serials = l['serial_numbers'] is List
            ? (l['serial_numbers'] as List).map((e) => e.toString()).toList()
            : <String>[];
        return LineDraft(
          itemId: l['item_id']?.toString() ?? '',
          itemLabel: item['name']?.toString() ?? '',
          unitId: l['unit_id']?.toString() ?? '',
          unitLabel:
              unit['symbol']?.toString() ?? unit['name']?.toString() ?? '',
          unitAllowDecimal: unit.containsKey('allow_decimal')
              ? unit['allow_decimal'] == true
              : true,
          quantityText: (l['quantity'] ?? 1).toString(),
          batchNo: l['batch_no']?.toString() ?? '',
          serialNumbers: serials,
          trackBatch: item['track_batch'] == true ||
              (l['batch_no']?.toString() ?? '').isNotEmpty,
          trackSerial: item['track_serial'] == true || serials.isNotEmpty,
          stockManagementType:
              item['stock_management_type']?.toString() ?? 'normal',
        );
      }).toList();
    } else {
      _lines = [LineDraft()];
    }

    _bootstrapPickers();
  }

  Future<void> _bootstrapPickers() async {
    try {
      final series = await ErpServices.list(
        '/voucher-series',
        params: {'voucher_type': 'purchase_challan'},
      );
      final godowns = await ErpServices.list('/godowns');
      if (!mounted) return;
      setState(() {
        _seriesList = series;
        if (_seriesId.isEmpty && series.isNotEmpty) {
          final def = series.firstWhere(
            (s) => s['is_default'] == true,
            orElse: () => series.first,
          );
          _seriesId = def['id'].toString();
        }
        if (_godownId.isEmpty && godowns.isNotEmpty) {
          final def = godowns.firstWhere(
            (g) => g['is_default'] == true,
            orElse: () => godowns.first,
          );
          _godownId = def['id'].toString();
          _godownLabel = def['name']?.toString() ?? '';
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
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
    if (_seriesId.isEmpty) {
      showErpSnack(context, 'Please select a voucher series.', isError: true);
      return;
    }

    final activeLines = _lines.where((l) => l.itemId.isNotEmpty).toList();
    final lineErr = ErpValidators.validateDocumentLines(
      activeLines.map((l) => l.toValidatorInput()).toList(),
      requireRate: false,
      allowDiscount: false,
      allowGst: false,
      isInward: true,
      requireSerials: true,
    );
    if (lineErr != null) {
      showErpSnack(context, lineErr, isError: true);
      return;
    }

    setState(() => _saving = true);
    try {
      final payload = {
        'voucher_series_id': _seriesId,
        'doc_date': _docDate,
        'party_id': _partyId,
        'godown_id': _godownId,
        'challan_purpose': _purpose,
        'notes': _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        'items': activeLines
            .map((l) => l.toPayload(godownId: _godownId, includePricing: false))
            .toList(),
      };
      if (_isEdit) {
        await ErpServices.put(
            '/purchase-challans/${widget.existing!['id']}', payload);
      } else {
        await ErpServices.post('/purchase-challans', payload);
      }
      if (!mounted) return;
      showErpSnack(
        context,
        _isEdit ? 'Purchase challan updated.' : 'Purchase challan created.',
      );
      Navigator.pop(context, true);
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
      appBar: AppBar(
        title:
            Text(_isEdit ? 'Edit Purchase Challan' : 'New Purchase Challan'),
      ),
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
                      value: _seriesList
                              .any((s) => s['id'].toString() == _seriesId)
                          ? _seriesId
                          : null,
                      decoration:
                          const InputDecoration(labelText: 'Voucher Series *'),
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
                      label: 'Challan Date *',
                      value: _docDate,
                      minDate:
                          ErpFormat.toLocalYmd(fy?['start_date']?.toString()),
                      maxDate:
                          ErpFormat.toLocalYmd(fy?['end_date']?.toString()),
                      onChanged: (d) => setState(() => _docDate = d),
                    ),
                    const SizedBox(height: 12),
                    AsyncPickerField(
                      label: 'Vendor / Supplier *',
                      valueId: _partyId,
                      valueLabel: _partyLabel,
                      fetchOptions: MasterPickers.vendors,
                      quickCreateLabel: 'New Vendor',
                      onQuickCreate: () => QuickCreateSheets.party(context,
                          defaultType: 'vendor'),
                      onSelected: (opt) => setState(() {
                        _partyId = opt.id;
                        _partyLabel = opt.label;
                      }),
                    ),
                    const SizedBox(height: 12),
                    AsyncPickerField(
                      label: 'Receive Godown *',
                      valueId: _godownId,
                      valueLabel: _godownLabel,
                      fetchOptions: MasterPickers.godowns,
                      quickCreateLabel: 'New Godown',
                      onQuickCreate: () => QuickCreateSheets.godown(context),
                      onSelected: (opt) => setState(() {
                        _godownId = opt.id;
                        _godownLabel = opt.label;
                      }),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _purpose,
                      decoration:
                          const InputDecoration(labelText: 'Challan Purpose *'),
                      items: const [
                        DropdownMenuItem(
                            value: 'pre_bill_receipt',
                            child: Text('Pre-Bill Receipt')),
                        DropdownMenuItem(
                            value: 'purchase_on_approval',
                            child: Text('Purchase on Approval')),
                        DropdownMenuItem(
                            value: 'returnable', child: Text('Returnable')),
                        DropdownMenuItem(
                            value: 'job_work', child: Text('Job Work')),
                        DropdownMenuItem(
                            value: 'other_than_purchase',
                            child: Text('Other than Purchase')),
                      ],
                      onChanged: (v) =>
                          setState(() => _purpose = v ?? 'pre_bill_receipt'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _notesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Notes'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Items (Inward Stock & Serial Entry)',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            LineItemsEditor(
              lines: _lines,
              mode: 'inward',
              isPurchase: true,
              defaultGodownId: _godownId,
              defaultGodownLabel: _godownLabel,
              showRateAndTax: false,
              showBatchAndSerial: true,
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
            child: Text(_saving
                ? 'Saving…'
                : (_isEdit ? 'Update Draft Challan' : 'Save Draft Challan')),
          ),
        ),
      ),
    );
  }
}
