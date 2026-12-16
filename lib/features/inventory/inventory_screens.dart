import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/validators/erp_validators.dart';
import '../../providers/auth_provider.dart';
import '../../services/erp_services.dart';
import '../../services/master_pickers.dart';
import '../../widgets/async_picker_field.dart';
import '../../widgets/line_items_editor.dart';
import '../../widgets/ui_kit.dart';

class InventoryHubScreen extends ConsumerWidget {
  const InventoryHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final cards = [
      if (auth.can('stock_transfer.view'))
        (
          title: 'Stock Transfers',
          subtitle: 'Godown-to-godown movement with batch & serial validation',
          icon: Icons.swap_horiz_rounded,
          color: AppColors.primary,
          bg: AppColors.primarySoft,
          page: const StockTransfersScreen(),
        ),
      if (auth.can('stock_adjustment.view'))
        (
          title: 'Stock Adjustments',
          subtitle: 'Physical variance, wastage, damage & excess (+IN / -OUT)',
          icon: Icons.tune_rounded,
          color: AppColors.amber700,
          bg: AppColors.amber50,
          page: const StockAdjustmentsScreen(),
        ),
      if (auth.can('item.view'))
        (
          title: 'Serial / IMEI Lookup',
          subtitle: 'Trace serial status, godown, warranty & movement history',
          icon: Icons.qr_code_2_rounded,
          color: AppColors.emerald600,
          bg: AppColors.emerald50,
          page: const SerialLookupScreen(),
        ),
      if (auth.can('item.edit'))
        (
          title: 'Opening Stock Entry',
          subtitle: 'Add opening balances with batch, expiry & serials',
          icon: Icons.add_box_outlined,
          color: AppColors.indigo600,
          bg: AppColors.indigo50,
          page: const OpeningStockScreen(),
        ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Inventory & Warehouse')),
      body: ListView.separated(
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
      ),
    );
  }
}

class StockTransfersScreen extends ConsumerStatefulWidget {
  const StockTransfersScreen({super.key});

  @override
  ConsumerState<StockTransfersScreen> createState() =>
      _StockTransfersScreenState();
}

class _StockTransfersScreenState extends ConsumerState<StockTransfersScreen> {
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
      final rows = await ErpServices.list('/stock-transfers');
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
      appBar: AppBar(title: const Text('Stock Transfers')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final ok = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const _StockTransferForm()),
          );
          if (ok == true) _load();
        },
        icon: const Icon(Icons.add),
        label: const Text('New Transfer'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? const EmptyStateView(
                  icon: Icons.swap_horiz_rounded,
                  title: 'No stock transfers yet',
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
                          title: Text(r['doc_no']?.toString() ?? '—',
                              style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.w700)),
                          subtitle: Text(
                              '${r['from_godown']?['name'] ?? ''} → ${r['to_godown']?['name'] ?? ''} • ${ErpFormat.date(r['doc_date']?.toString())}'),
                          trailing: r['status'] == 'draft'
                              ? TextButton(
                                  onPressed: () async {
                                    await ErpServices.post(
                                        '/stock-transfers/${r['id']}/post');
                                    _load();
                                  },
                                  child: const Text('Post'),
                                )
                              : StatusBadge(
                                  status: r['status']?.toString() ?? ''),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

class _StockTransferForm extends ConsumerStatefulWidget {
  const _StockTransferForm();

  @override
  ConsumerState<_StockTransferForm> createState() => _StockTransferFormState();
}

class _StockTransferFormState extends ConsumerState<_StockTransferForm> {
  final _formKey = GlobalKey<FormState>();
  late String _docDate;
  String _seriesId = '';
  String _fromGodownId = '';
  String _fromGodownLabel = '';
  String _toGodownId = '';
  String _toGodownLabel = '';
  final List<LineDraft> _lines = [LineDraft()];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _docDate = ref.read(authProvider).defaultDocDate;
    ErpServices.list('/voucher-series',
            params: {'voucher_type': 'stock_transfer'})
        .then((s) {
      if (mounted && s.isNotEmpty) {
        setState(() => _seriesId = s.first['id'].toString());
      }
    }).catchError((_) {});
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_fromGodownId == _toGodownId) {
      showErpSnack(context, 'Destination godown must be different from source.',
          isError: true);
      return;
    }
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
      requireRate: false,
      allowDiscount: false,
      allowGst: false,
      isInward: false,
      requireSerials: true,
    );
    if (lineErr != null) {
      showErpSnack(context, lineErr, isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await ErpServices.post('/stock-transfers', {
        if (_seriesId.isNotEmpty) 'voucher_series_id': _seriesId,
        'doc_date': _docDate,
        'from_godown_id': _fromGodownId,
        'to_godown_id': _toGodownId,
        'items': active
            .map((l) =>
                l.toPayload(godownId: _fromGodownId, includePricing: false))
            .toList(),
      });
      if (mounted) {
        showErpSnack(context, 'Stock transfer created.');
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
      appBar: AppBar(title: const Text('New Stock Transfer')),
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
                      label: 'Transfer Date *',
                      value: _docDate,
                      minDate: ErpFormat.toLocalYmd(fy?['start_date']?.toString()),
                      maxDate: ErpFormat.toLocalYmd(fy?['end_date']?.toString()),
                      onChanged: (d) => setState(() => _docDate = d),
                    ),
                    const SizedBox(height: 12),
                    AsyncPickerField(
                      label: 'From Godown *',
                      valueId: _fromGodownId,
                      valueLabel: _fromGodownLabel,
                      fetchOptions: MasterPickers.godowns,
                      onSelected: (opt) => setState(() {
                        _fromGodownId = opt.id;
                        _fromGodownLabel = opt.label;
                      }),
                    ),
                    const SizedBox(height: 12),
                    AsyncPickerField(
                      label: 'To Godown *',
                      valueId: _toGodownId,
                      valueLabel: _toGodownLabel,
                      fetchOptions: MasterPickers.godowns,
                      onSelected: (opt) => setState(() {
                        _toGodownId = opt.id;
                        _toGodownLabel = opt.label;
                      }),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            LineItemsEditor(
              lines: _lines,
              mode: 'outward',
              defaultGodownId: _fromGodownId,
              defaultGodownLabel: _fromGodownLabel,
              showRateAndTax: false,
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
            child: Text(_saving ? 'Saving…' : 'Create Transfer'),
          ),
        ),
      ),
    );
  }
}

class StockAdjustmentsScreen extends StatefulWidget {
  const StockAdjustmentsScreen({super.key});

  @override
  State<StockAdjustmentsScreen> createState() => _StockAdjustmentsScreenState();
}

class _StockAdjustmentsScreenState extends State<StockAdjustmentsScreen> {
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
      final rows = await ErpServices.list('/stock-adjustments');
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
      appBar: AppBar(title: const Text('Stock Adjustments')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? const EmptyStateView(
                  icon: Icons.tune_rounded,
                  title: 'No stock adjustments yet',
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _rows.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final r = _rows[i];
                      return Card(
                        child: ListTile(
                          title: Text(r['doc_no']?.toString() ?? '—',
                              style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.w700)),
                          subtitle: Text(
                              '${ErpFormat.titleize(r['reason']?.toString() ?? r['adjustment_type']?.toString())} • ${ErpFormat.date(r['doc_date']?.toString())}'),
                          trailing: r['status'] == 'draft'
                              ? TextButton(
                                  onPressed: () async {
                                    await ErpServices.post(
                                        '/stock-adjustments/${r['id']}/post');
                                    _load();
                                  },
                                  child: const Text('Post'),
                                )
                              : StatusBadge(
                                  status: r['status']?.toString() ?? ''),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

class OpeningStockScreen extends ConsumerStatefulWidget {
  const OpeningStockScreen({super.key});

  @override
  ConsumerState<OpeningStockScreen> createState() => _OpeningStockScreenState();
}

class _OpeningStockScreenState extends ConsumerState<OpeningStockScreen> {
  final _formKey = GlobalKey<FormState>();
  String _godownId = '';
  String _godownLabel = '';
  late String _docDate;
  final List<LineDraft> _lines = [LineDraft()];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _docDate = ref.read(authProvider).defaultDocDate;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final active = _lines.where((l) => l.itemId.isNotEmpty).toList();
    final err = ErpValidators.validateDocumentLines(
      active.map((l) => l.toValidatorInput()).toList(),
      requireRate: true,
      isInward: true,
      requireSerials: true,
    );
    if (err != null) {
      showErpSnack(context, err, isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await ErpServices.post('/opening-stock', {
        'godown_id': _godownId,
        'as_on_date': _docDate,
        'items': active
            .map((l) => l.toPayload(godownId: _godownId, includePricing: true))
            .toList(),
      });
      if (mounted) {
        showErpSnack(context, 'Opening stock recorded.');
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
    return Scaffold(
      appBar: AppBar(title: const Text('Opening Stock Entry')),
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
                      label: 'As-On Date *',
                      value: _docDate,
                      onChanged: (d) => setState(() => _docDate = d),
                    ),
                    const SizedBox(height: 12),
                    AsyncPickerField(
                      label: 'Godown *',
                      valueId: _godownId,
                      valueLabel: _godownLabel,
                      fetchOptions: MasterPickers.godowns,
                      onSelected: (opt) => setState(() {
                        _godownId = opt.id;
                        _godownLabel = opt.label;
                      }),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            LineItemsEditor(
              lines: _lines,
              mode: 'inward',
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
            child: Text(_saving ? 'Saving…' : 'Save Opening Stock'),
          ),
        ),
      ),
    );
  }
}

class SerialLookupScreen extends StatefulWidget {
  const SerialLookupScreen({super.key});

  @override
  State<SerialLookupScreen> createState() => _SerialLookupScreenState();
}

class _SerialLookupScreenState extends State<SerialLookupScreen> {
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
      final rows = await ErpServices.list('/serial-numbers', params: {
        if (_search.isNotEmpty) 'search': _search,
      });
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
      appBar: AppBar(title: const Text('Serial / IMEI Lookup')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search serial #, IMEI or batch #…',
                prefixIcon: Icon(Icons.search, size: 18),
              ),
              onSubmitted: (v) {
                _search = v.trim();
                _load();
              },
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _rows.isEmpty
                    ? const EmptyStateView(
                        icon: Icons.qr_code_2_rounded,
                        title: 'No serial numbers found',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        itemCount: _rows.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final s = _rows[i];
                          return Card(
                            child: ListTile(
                              title: Text(
                                s['serial_no']?.toString() ?? '—',
                                style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.w700),
                              ),
                              subtitle: Text(
                                '${s['item']?['name'] ?? ''} • ${s['godown']?['name'] ?? ''}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: StatusBadge(
                                  status: s['status']?.toString() ?? 'in_stock'),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
