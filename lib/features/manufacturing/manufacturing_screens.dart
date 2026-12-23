import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/validators/erp_validators.dart';
import '../../providers/auth_provider.dart';
import '../../services/erp_services.dart';
import '../../widgets/serial_selector_sheet.dart';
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
                          onTap: () {
                            if (widget.endpoint == '/production-vouchers') {
                              _showProductionDetail(r['id'].toString());
                            } else if (widget.endpoint == '/job-work-orders' ||
                                widget.endpoint == '/job-work-receipts') {
                              _showJobWorkDetail(r['id'].toString());
                            }
                          },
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
                                    if (widget.endpoint == '/production-vouchers') {
                                      final posted = await showModalBottomSheet<bool>(
                                        context: context,
                                        isScrollControlled: true,
                                        useSafeArea: true,
                                        shape: const RoundedRectangleBorder(
                                          borderRadius: BorderRadius.vertical(
                                              top: Radius.circular(20)),
                                        ),
                                        builder: (_) => _PostProductionSheet(
                                          voucherId: r['id'].toString(),
                                          docNo: title,
                                        ),
                                      );
                                      if (posted == true) _load();
                                      return;
                                    }
                                    if (widget.endpoint == '/job-work-orders' ||
                                        widget.endpoint == '/job-work-receipts') {
                                      final posted = await showModalBottomSheet<bool>(
                                        context: context,
                                        isScrollControlled: true,
                                        useSafeArea: true,
                                        shape: const RoundedRectangleBorder(
                                          borderRadius: BorderRadius.vertical(
                                              top: Radius.circular(20)),
                                        ),
                                        builder: (_) => _PostJobWorkSheet(
                                          endpoint: widget.endpoint,
                                          id: r['id'].toString(),
                                          docNo: title,
                                          isReceipt: widget.endpoint ==
                                              '/job-work-receipts',
                                        ),
                                      );
                                      if (posted == true) _load();
                                      return;
                                    }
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

  Future<void> _showJobWorkDetail(String id) async {
    try {
      final doc = await ErpServices.get('${widget.endpoint}/$id');
      if (!mounted) return;
      final items = (doc['items'] as List?) ?? const [];
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => Padding(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        doc['doc_no']?.toString() ?? 'Job Work',
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                    ),
                    StatusBadge(status: doc['status']?.toString() ?? 'draft'),
                  ],
                ),
                const SizedBox(height: 10),
                for (final raw in items) ...[
                  Text(
                    '${raw['item']?['name'] ?? 'Item'} — ${raw['quantity'] ?? 0} ${raw['unit']?['symbol'] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (raw['serial_numbers'] is List &&
                      (raw['serial_numbers'] as List).isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 8),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: (raw['serial_numbers'] as List)
                            .map((s) => Chip(
                                  label: Text(s.toString(),
                                      style: const TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 11)),
                                  visualDensity: VisualDensity.compact,
                                ))
                            .toList(),
                      ),
                    )
                  else
                    const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ),
      );
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    }
  }

  Future<void> _showProductionDetail(String id) async {
    try {
      final pv = await ErpServices.get('/production-vouchers/$id');
      if (!mounted) return;
      final comps = (pv['components'] as List?) ?? const [];
      final outs = (pv['outputs'] as List?) ?? const [];
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => Padding(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Production ${pv['doc_no'] ?? ''}',
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                    ),
                    StatusBadge(status: pv['status']?.toString() ?? 'draft'),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('Raw Materials Consumed',
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                ...comps.map((raw) {
                  final c = raw as Map;
                  final serials = (c['serial_numbers'] as List?) ?? const [];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${c['component_item']?['name'] ?? 'Raw Item'} — ${c['actual_quantity'] ?? c['planned_quantity']} ${c['unit']?['symbol'] ?? ''}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        if (serials.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: serials
                                  .map((s) => Chip(
                                        label: Text(s.toString(),
                                            style: const TextStyle(
                                                fontSize: 11)),
                                        visualDensity: VisualDensity.compact,
                                      ))
                                  .toList(),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
                const Divider(),
                const Text('Outputs, By-Products & Wastage',
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                ...outs.map((raw) {
                  final o = raw as Map;
                  final serials = (o['serial_numbers'] as List?) ?? const [];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${o['item']?['name'] ?? 'Output'} (${ErpFormat.titleize(o['output_type']?.toString() ?? 'good_product')}) — ${o['actual_quantity'] ?? o['planned_quantity']} ${o['unit']?['symbol'] ?? ''}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        if (serials.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: serials
                                  .map((s) => Chip(
                                        label: Text(s.toString(),
                                            style: const TextStyle(
                                                fontSize: 11)),
                                        visualDensity: VisualDensity.compact,
                                      ))
                                  .toList(),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      );
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    }
  }
}

class _PostJobWorkSheet extends StatefulWidget {
  final String endpoint;
  final String id;
  final String docNo;
  final bool isReceipt;

  const _PostJobWorkSheet({
    required this.endpoint,
    required this.id,
    required this.docNo,
    required this.isReceipt,
  });

  @override
  State<_PostJobWorkSheet> createState() => _PostJobWorkSheetState();
}

class _PostJobWorkSheetState extends State<_PostJobWorkSheet> {
  bool _loading = true;
  bool _posting = false;
  Map<String, dynamic> _doc = const {};
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final doc = await ErpServices.get('${widget.endpoint}/${widget.id}');
      if (!mounted) return;
      final list = ((doc['items'] as List?) ?? const []).map((raw) {
        final it = raw as Map;
        final item = it['item'] is Map ? it['item'] as Map : const {};
        final serials = it['serial_numbers'] is List
            ? (it['serial_numbers'] as List).map((e) => e.toString()).toList()
            : <String>[];
        return <String, dynamic>{
          'id': it['id']?.toString() ?? '',
          'item_id': it['item_id']?.toString() ?? '',
          'item_name': item['name']?.toString() ?? 'Item',
          'quantity': ErpFormat.toDouble(it['quantity']),
          'track_serial': item['track_serial'] == true ||
              item['stock_management_type'] == 'serial',
          'serials': serials,
        };
      }).toList();
      setState(() {
        _doc = doc;
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        showErpSnack(context, apiErrorMessage(e), isError: true);
        Navigator.pop(context, false);
      }
    }
  }

  Future<void> _post() async {
    for (final it in _items) {
      if (it['track_serial'] == true) {
        final req = (it['quantity'] as double).round();
        final serials = it['serials'] as List<String>;
        if (serials.length != req) {
          showErpSnack(
            context,
            '${it['item_name']} requires $req serial(s); have ${serials.length}.',
            isError: true,
          );
          return;
        }
      }
    }

    setState(() => _posting = true);
    try {
      await ErpServices.post('${widget.endpoint}/${widget.id}/post', {
        'items': _items
            .map((it) => {
                  'id': it['id'],
                  'serial_numbers': it['serials'],
                })
            .toList(),
      });
      if (mounted) {
        showErpSnack(
          context,
          widget.isReceipt
              ? 'Job Work Receipt posted — stock IN updated.'
              : 'Job Work Order posted — stock OUT updated.',
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: _loading
          ? const SizedBox(
              height: 160,
              child: Center(child: CircularProgressIndicator()),
            )
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${widget.isReceipt ? 'Post Receipt (Stock IN)' : 'Post Order (Stock OUT)'} — ${widget.docNo}',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  ..._items.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final it = entry.value;
                    final isSerial = it['track_serial'] == true;
                    final qty = it['quantity'] as double;
                    final req = qty.round();
                    final serials = it['serials'] as List<String>;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${it['item_name']} — Qty: ${ErpFormat.number(qty)}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            if (isSerial) ...[
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.qr_code, size: 16),
                                label: Text(
                                  widget.isReceipt
                                      ? 'Receive Serials (${serials.length}/$req)'
                                      : 'Select Serials (${serials.length}/$req)',
                                ),
                                onPressed: () async {
                                  final picked = widget.isReceipt
                                      ? await showInwardSerialEntrySheet(
                                          context,
                                          itemName: it['item_name'].toString(),
                                          quantity: qty,
                                          initialSerials: serials,
                                        )
                                      : await showOutwardSerialSelectorSheet(
                                          context,
                                          itemId: it['item_id'].toString(),
                                          itemName: it['item_name'].toString(),
                                          godownId: _doc['godown_id']
                                                  ?.toString() ??
                                              _doc['source_godown_id']
                                                  ?.toString() ??
                                              '',
                                          quantity: qty,
                                          initialSelected: serials,
                                        );
                                  if (picked != null && mounted) {
                                    setState(() =>
                                        _items[idx]['serials'] = picked);
                                  }
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: _posting ? null : _post,
                    child: Text(_posting ? 'Posting…' : 'Confirm & Post'),
                  ),
                ],
              ),
            ),
    );
  }
}

class _PostProductionSheet extends StatefulWidget {
  final String voucherId;
  final String docNo;
  const _PostProductionSheet({required this.voucherId, required this.docNo});

  @override
  State<_PostProductionSheet> createState() => _PostProductionSheetState();
}

class _PostProductionSheetState extends State<_PostProductionSheet> {
  bool _loading = true;
  bool _posting = false;
  Map<String, dynamic> _voucher = const {};
  List<Map<String, dynamic>> _comps = [];
  List<Map<String, dynamic>> _outs = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final pv = await ErpServices.get('/production-vouchers/${widget.voucherId}');
      if (!mounted) return;
      final comps = ((pv['components'] as List?) ?? const []).map((raw) {
        final c = raw as Map;
        final item = c['component_item'] is Map ? c['component_item'] as Map : const {};
        final unit = c['unit'] is Map ? c['unit'] as Map : const {};
        return <String, dynamic>{
          'id': c['id']?.toString() ?? '',
          'item_id': c['component_item_id']?.toString() ?? '',
          'item_name': item['name']?.toString() ?? 'Raw Input',
          'unit_symbol': unit['symbol']?.toString() ?? '',
          'allow_decimal': unit.containsKey('allow_decimal') ? unit['allow_decimal'] == true : true,
          'track_serial': item['track_serial'] == true || item['stock_management_type'] == 'serial',
          'qty_text': (c['planned_quantity'] ?? 0).toString(),
          'serials': (c['serial_numbers'] is List)
              ? (c['serial_numbers'] as List).map((e) => e.toString()).toList()
              : <String>[],
        };
      }).toList();

      final outs = ((pv['outputs'] as List?) ?? const []).map((raw) {
        final o = raw as Map;
        final item = o['item'] is Map ? o['item'] as Map : const {};
        final unit = o['unit'] is Map ? o['unit'] as Map : const {};
        return <String, dynamic>{
          'id': o['id']?.toString() ?? '',
          'item_id': o['item_id']?.toString() ?? '',
          'item_name': item['name']?.toString() ?? 'Output Item',
          'output_type': o['output_type']?.toString() ?? 'good_product',
          'unit_symbol': unit['symbol']?.toString() ?? '',
          'allow_decimal': unit.containsKey('allow_decimal') ? unit['allow_decimal'] == true : true,
          'track_serial': item['track_serial'] == true || item['stock_management_type'] == 'serial',
          'qty_text': (o['planned_quantity'] ?? 0).toString(),
          'cost_allocation_percent': (o['cost_allocation_percent'] ?? 0).toString(),
          'serials': (o['serial_numbers'] is List)
              ? (o['serial_numbers'] as List).map((e) => e.toString()).toList()
              : <String>[],
        };
      }).toList();

      setState(() {
        _voucher = pv;
        _comps = comps;
        _outs = outs;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        showErpSnack(context, apiErrorMessage(e), isError: true);
        Navigator.pop(context, false);
      }
    }
  }

  Future<void> _submit() async {
    for (final c in _comps) {
      final qty = double.tryParse(c['qty_text']?.toString() ?? '') ?? 0;
      final isSerial = c['track_serial'] == true;
      final allowDecimal = (c['allow_decimal'] == true) && !isSerial;
      if (!allowDecimal && !ErpValidators.isWholeNumber(qty)) {
        showErpSnack(context, '${c['item_name']}: enter a whole number.', isError: true);
        return;
      }
      if (isSerial && qty > 0) {
        final req = qty.round();
        final serials = c['serials'] as List<String>;
        if (serials.length != req) {
          showErpSnack(
            context,
            '${c['item_name']} requires $req consumed serial(s); selected ${serials.length}.',
            isError: true,
          );
          return;
        }
      }
    }
    for (final o in _outs) {
      final qty = double.tryParse(o['qty_text']?.toString() ?? '') ?? 0;
      final isSerial = o['track_serial'] == true;
      final allowDecimal = (o['allow_decimal'] == true) && !isSerial;
      if (!allowDecimal && !ErpValidators.isWholeNumber(qty)) {
        showErpSnack(context, '${o['item_name']}: enter a whole number.', isError: true);
        return;
      }
      if (isSerial && qty > 0) {
        final req = qty.round();
        final serials = o['serials'] as List<String>;
        if (serials.length != req) {
          showErpSnack(
            context,
            '${o['item_name']} requires $req produced serial(s); entered ${serials.length}.',
            isError: true,
          );
          return;
        }
      }
    }

    setState(() => _posting = true);
    try {
      var goodSum = 0.0;
      var totalSum = 0.0;
      for (final o in _outs) {
        final q = double.tryParse(o['qty_text']?.toString() ?? '') ?? 0;
        totalSum += q;
        if (o['output_type'] == 'good_product') goodSum += q;
      }
<<<<<<< HEAD
      await ErpServices.post(
          '/production-vouchers/${widget.voucherId}/post', {
=======
      await ErpServices.post('/production-vouchers/${widget.voucherId}/post', {
>>>>>>> 2674bc2e7317e9114de8588c1ed3a5bb4c544a60
        'actual_output_quantity': goodSum > 0
            ? goodSum
            : (totalSum > 0 ? totalSum : _voucher['planned_output_quantity'] ?? 1),
        'components': _comps
            .map((c) => {
                  'id': c['id'],
                  'actual_quantity': double.tryParse(c['qty_text']?.toString() ?? '') ?? 0,
                  'serial_numbers': c['serials'],
                })
            .toList(),
        'outputs': _outs
            .map((o) => {
                  'id': o['id'],
                  'actual_quantity': double.tryParse(o['qty_text']?.toString() ?? '') ?? 0,
                  'cost_allocation_percent':
                      double.tryParse(o['cost_allocation_percent']?.toString() ?? '') ?? 0,
                  'serial_numbers': o['serials'],
                })
            .toList(),
      });
      if (mounted) {
        showErpSnack(context, 'Production posted.');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: _loading
          ? const SizedBox(
              height: 180,
              child: Center(child: CircularProgressIndicator()),
            )
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Post Production — ${widget.docNo}',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  const Text('Raw Materials Consumed',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  ..._comps.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final c = entry.value;
                    final isSerial = c['track_serial'] == true;
                    final allowDecimal = (c['allow_decimal'] == true) && !isSerial;
                    final qty = double.tryParse(c['qty_text']?.toString() ?? '') ?? 0;
                    final req = qty > 0 ? qty.round() : 0;
                    final serials = c['serials'] as List<String>;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text('${c['item_name']} (${c['unit_symbol']})',
                                      style: const TextStyle(fontWeight: FontWeight.w600)),
                                ),
                                SizedBox(
                                  width: 90,
                                  child: TextFormField(
                                    initialValue: c['qty_text']?.toString() ?? '0',
                                    keyboardType: TextInputType.numberWithOptions(
                                      decimal: allowDecimal,
                                    ),
                                    inputFormatters: [
                                      allowDecimal
                                          ? FilteringTextInputFormatter.allow(
                                              RegExp(r'^\d*\.?\d{0,4}'))
                                          : FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    decoration: const InputDecoration(
                                      labelText: 'Actual',
                                      isDense: true,
                                    ),
                                    onChanged: (v) => setState(
                                        () => _comps[idx]['qty_text'] = v),
                                  ),
                                ),
                              ],
                            ),
                            if (isSerial) ...[
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.qr_code, size: 16),
                                label: Text(
                                    'Consumed Serials (${serials.length}/$req)'),
                                onPressed: () async {
                                  final picked =
                                      await showOutwardSerialSelectorSheet(
                                    context,
                                    itemId: c['item_id'].toString(),
                                    itemName: c['item_name'].toString(),
                                    godownId: _voucher['consumption_godown_id']
                                            ?.toString() ??
                                        '',
                                    godownName:
                                        _voucher['consumption_godown_name']
                                            ?.toString(),
                                    quantity: qty,
                                    initialSelected: serials,
                                  );
                                  if (picked != null && mounted) {
                                    setState(
                                        () => _comps[idx]['serials'] = picked);
                                  }
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                  const Text('Outputs, By-Products & Wastage',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  ..._outs.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final o = entry.value;
                    final isSerial = o['track_serial'] == true;
                    final allowDecimal = (o['allow_decimal'] == true) && !isSerial;
                    final qty = double.tryParse(o['qty_text']?.toString() ?? '') ?? 0;
                    final req = qty > 0 ? qty.round() : 0;
                    final serials = o['serials'] as List<String>;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${o['item_name']} · ${ErpFormat.titleize(o['output_type'].toString())} (${o['unit_symbol']})',
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                ),
                                SizedBox(
                                  width: 90,
                                  child: TextFormField(
                                    initialValue: o['qty_text']?.toString() ?? '0',
                                    keyboardType: TextInputType.numberWithOptions(
                                      decimal: allowDecimal,
                                    ),
                                    inputFormatters: [
                                      allowDecimal
                                          ? FilteringTextInputFormatter.allow(
                                              RegExp(r'^\d*\.?\d{0,4}'))
                                          : FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    decoration: const InputDecoration(
                                      labelText: 'Actual',
                                      isDense: true,
                                    ),
                                    onChanged: (v) =>
                                        setState(() => _outs[idx]['qty_text'] = v),
                                  ),
                                ),
                              ],
                            ),
                            if (isSerial) ...[
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.qr_code_2, size: 16),
                                label: Text(
                                    'Produced Serials (${serials.length}/$req)'),
                                onPressed: () async {
                                  final entered =
                                      await showInwardSerialEntrySheet(
                                    context,
                                    itemName: o['item_name'].toString(),
                                    quantity: qty,
                                    initialSerials: serials,
                                  );
                                  if (entered != null && mounted) {
                                    setState(
                                        () => _outs[idx]['serials'] = entered);
                                  }
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _posting ? null : _submit,
                    child: Text(_posting ? 'Posting…' : 'Post Production'),
                  ),
                ],
              ),
            ),
    );
  }
}
