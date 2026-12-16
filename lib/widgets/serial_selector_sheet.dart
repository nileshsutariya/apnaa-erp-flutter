import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../services/erp_services.dart';
import 'ui_kit.dart';

/// Outward In-Stock Serial Selector (Delivery Challan, Sales Invoice, Stock Transfer, Purchase Return).
/// Enforces whole-number quantity match and blocks serials already selected on other lines of the same item.
Future<List<String>?> showOutwardSerialSelectorSheet(
  BuildContext context, {
  required String itemId,
  required String itemName,
  required String godownId,
  String? godownName,
  String? batchNo,
  required double quantity,
  required List<String> initialSelected,
  Map<String, int> usedOnOtherLines = const {},
}) async {
  return showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _OutwardSerialSheet(
      itemId: itemId,
      itemName: itemName,
      godownId: godownId,
      godownName: godownName,
      batchNo: batchNo,
      quantity: quantity,
      initialSelected: initialSelected,
      usedOnOtherLines: usedOnOtherLines,
    ),
  );
}

class _OutwardSerialSheet extends StatefulWidget {
  final String itemId;
  final String itemName;
  final String godownId;
  final String? godownName;
  final String? batchNo;
  final double quantity;
  final List<String> initialSelected;
  final Map<String, int> usedOnOtherLines;

  const _OutwardSerialSheet({
    required this.itemId,
    required this.itemName,
    required this.godownId,
    this.godownName,
    this.batchNo,
    required this.quantity,
    required this.initialSelected,
    required this.usedOnOtherLines,
  });

  @override
  State<_OutwardSerialSheet> createState() => _OutwardSerialSheetState();
}

class _OutwardSerialSheetState extends State<_OutwardSerialSheet> {
  List<Map<String, dynamic>> _available = const [];
  late List<String> _selected;
  String _search = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _selected = List<String>.from(widget.initialSelected);
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      final rows = await ErpServices.itemSerials(
        widget.itemId,
        godownId: widget.godownId,
        status: 'in_stock',
        batchNo: widget.batchNo,
      );
      if (!mounted) return;
      setState(() {
        _available = rows;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _available = const [];
        _loading = false;
      });
    }
  }

  int get _reqQty =>
      widget.quantity > 0 ? widget.quantity.round() : 0;

  bool get _isValidWholeQty =>
      widget.quantity > 0 && (widget.quantity - widget.quantity.round()).abs() <= 0.001;

  void _save() {
    if (!_isValidWholeQty) {
      showErpSnack(
        context,
        'Quantity for "${widget.itemName}" must be a whole number greater than 0.',
        isError: true,
      );
      return;
    }
    final unique = _selected.where((s) => s.trim().isNotEmpty).toSet().toList();
    if (unique.length != _reqQty) {
      showErpSnack(
        context,
        'Please select exactly $_reqQty serial number(s) matching quantity (${unique.length}/$_reqQty selected).',
        isError: true,
      );
      return;
    }
    Navigator.pop(context, unique);
  }

  @override
  Widget build(BuildContext context) {
    final selectable = _available
        .where((s) => !widget.usedOnOtherLines.containsKey(s['serial_no']?.toString()))
        .toList();
    final filtered = _available.where((s) {
      if (_search.isEmpty) return true;
      return (s['serial_no']?.toString() ?? '')
          .toLowerCase()
          .contains(_search.toLowerCase());
    }).toList();

    final countMatch = _isValidWholeQty && _selected.length == _reqQty;

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, scrollCtrl) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.borderStrong,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Select In-Stock Serials',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        widget.itemName,
                        style: const TextStyle(fontSize: 13, color: AppColors.ink500),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: countMatch ? AppColors.emerald50 : AppColors.amber50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: countMatch ? AppColors.emerald200 : AppColors.amber200,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Required: $_reqQty  •  Selected: ${_selected.length}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: countMatch ? AppColors.emerald600 : AppColors.amber700,
                    ),
                  ),
                ),
                if (selectable.isNotEmpty && _reqQty > 0)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _selected = selectable
                            .take(_reqQty)
                            .map((s) => s['serial_no'].toString())
                            .toList();
                      });
                    },
                    child: Text('Auto-select ${_reqQty.clamp(0, selectable.length)}'),
                  ),
                if (_selected.isNotEmpty)
                  TextButton(
                    onPressed: () => setState(() => _selected.clear()),
                    child: const Text('Clear'),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Filter available serial numbers…',
                prefixIcon: Icon(Icons.search, size: 18),
              ),
              onChanged: (v) => setState(() => _search = v.trim()),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _available.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'No in-stock serial numbers found in ${widget.godownName ?? "selected godown"}.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.amber700),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollCtrl,
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final row = filtered[i];
                          final sn = row['serial_no']?.toString() ?? '';
                          final batch = row['batch_no']?.toString();
                          final usedLine = widget.usedOnOtherLines[sn];
                          final checked = _selected.contains(sn);
                          final disabled = usedLine != null && !checked;

                          return CheckboxListTile(
                            value: checked,
                            enabled: !disabled,
                            title: Text(
                              sn,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: usedLine != null
                                ? Text('Already selected on line $usedLine')
                                : (batch != null && batch.isNotEmpty)
                                    ? Text('Batch: $batch')
                                    : null,
                            onChanged: disabled
                                ? null
                                : (val) {
                                    setState(() {
                                      if (val == true) {
                                        if (!_selected.contains(sn)) {
                                          _selected.add(sn);
                                        }
                                      } else {
                                        _selected.remove(sn);
                                      }
                                    });
                                  },
                          );
                        },
                      ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _save,
                  child: Text('Save Serials (${_selected.length}/$_reqQty)'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Inward Serial Entry Sheet (Purchase Bill, Opening Stock, Sales Return).
Future<List<String>?> showInwardSerialEntrySheet(
  BuildContext context, {
  required String itemName,
  required double quantity,
  required List<String> initialSerials,
}) async {
  return showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _InwardSerialSheet(
      itemName: itemName,
      quantity: quantity,
      initialSerials: initialSerials,
    ),
  );
}

class _InwardSerialSheet extends StatefulWidget {
  final String itemName;
  final double quantity;
  final List<String> initialSerials;

  const _InwardSerialSheet({
    required this.itemName,
    required this.quantity,
    required this.initialSerials,
  });

  @override
  State<_InwardSerialSheet> createState() => _InwardSerialSheetState();
}

class _InwardSerialSheetState extends State<_InwardSerialSheet> {
  final _inputCtrl = TextEditingController();
  late List<String> _serials;

  @override
  void initState() {
    super.initState();
    _serials = List<String>.from(widget.initialSerials);
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  int get _reqQty => widget.quantity > 0 ? widget.quantity.round() : 0;

  void _addFromInput() {
    final raw = _inputCtrl.text;
    if (raw.trim().isEmpty) return;
    final tokens = raw
        .split(RegExp(r'[\s,;]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    setState(() {
      for (final t in tokens) {
        if (!_serials.contains(t)) _serials.add(t);
      }
      _inputCtrl.clear();
    });
  }

  void _autoGenerate() {
    if (_reqQty <= 0) return;
    final suffix = DateTime.now().millisecondsSinceEpoch.toString().substring(8);
    setState(() {
      _serials = List.generate(
        _reqQty,
        (i) => 'SN-$suffix-${(i + 1).toString().padLeft(3, '0')}',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final match = _reqQty > 0 && _serials.length == _reqQty;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.5,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, scrollCtrl) => Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Enter Serial / IMEI Numbers',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          widget.itemName,
                          style: const TextStyle(fontSize: 13, color: AppColors.ink500),
                        ),
                      ],
                    ),
                  ),
                  if (_reqQty > 0)
                    TextButton(
                      onPressed: _autoGenerate,
                      child: Text('Auto-gen $_reqQty'),
                    ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: match ? AppColors.emerald50 : AppColors.amber50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: match ? AppColors.emerald200 : AppColors.amber200,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Required: $_reqQty  •  Added: ${_serials.length}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: match ? AppColors.emerald600 : AppColors.amber700,
                      ),
                    ),
                  ),
                  if (_serials.isNotEmpty)
                    TextButton(
                      onPressed: () => setState(() => _serials.clear()),
                      child: const Text('Clear all'),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Type or paste serials (comma/space separated)',
                        hintText: 'SN-001, SN-002…',
                      ),
                      onSubmitted: (_) => _addFromInput(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _addFromInput,
                    child: const Text('Add'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollCtrl,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _serials
                      .map(
                        (sn) => Chip(
                          label: Text(
                            sn,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12,
                            ),
                          ),
                          onDeleted: () => setState(() => _serials.remove(sn)),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      if (_reqQty > 0 && _serials.length != _reqQty) {
                        showErpSnack(
                          context,
                          'Please enter exactly $_reqQty unique serial number(s); currently ${_serials.length}.',
                          isError: true,
                        );
                        return;
                      }
                      Navigator.pop(context, _serials);
                    },
                    child: Text('Save Serials (${_serials.length}/$_reqQty)'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
