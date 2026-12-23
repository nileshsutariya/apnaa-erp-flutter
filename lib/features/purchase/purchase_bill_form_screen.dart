import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/indian_states.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/formatters.dart';
import '../../core/validators/erp_validators.dart';
import '../../providers/auth_provider.dart';
import '../../services/erp_services.dart';
import '../../services/master_pickers.dart';
import '../../widgets/async_picker_field.dart';
import '../../widgets/line_items_editor.dart';
import '../../widgets/quick_create_sheets.dart';
import '../../widgets/ui_kit.dart';

class PurchaseBillFormScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic>? existing;
  final Map<String, dynamic>? prefill;

  const PurchaseBillFormScreen({super.key, this.existing, this.prefill});

  @override
  ConsumerState<PurchaseBillFormScreen> createState() =>
      _PurchaseBillFormScreenState();
}

class _PurchaseBillFormScreenState
    extends ConsumerState<PurchaseBillFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _supInvNoCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  List<Map<String, dynamic>> _seriesList = const [];
  String _seriesId = '';
  late String _docDate;
  late String _supInvDate;
  String _partyId = '';
  String _partyLabel = '';
  String _godownId = '';
  String _godownLabel = '';
  String _posStateCode = '24';
  bool _isReverseCharge = false;
  late List<LineDraft> _lines;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  Map<String, dynamic>? get _selectedSeries {
    for (final s in _seriesList) {
      if (s['id']?.toString() == _seriesId) return s;
    }
    return null;
  }

  bool get _isGstEnabled {
    final dualEnabled = ref.read(authProvider).dualGstModeEnabled;
    if (!dualEnabled) return true;
    final s = _selectedSeries;
    if (s != null) return s['is_gst'] != false;
    return widget.existing?['is_gst'] != false;
  }

  bool get _includeInGstReports {
    final dualEnabled = ref.read(authProvider).dualGstModeEnabled;
    if (!dualEnabled) return true;
    final s = _selectedSeries;
    if (s != null) {
      return s.containsKey('include_in_gst_reports')
          ? s['include_in_gst_reports'] != false
          : _isGstEnabled;
    }
    return _isGstEnabled;
  }

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authProvider);
    final src = widget.existing ?? widget.prefill;
    _docDate = widget.existing?['doc_date'] != null
        ? widget.existing!['doc_date'].toString().substring(0, 10)
        : auth.defaultDocDate;
    _supInvDate = widget.existing?['supplier_invoice_date'] != null
        ? widget.existing!['supplier_invoice_date'].toString().substring(0, 10)
        : _docDate;
    _supInvNoCtrl.text = widget.existing?['supplier_invoice_no']?.toString() ?? '';
    _seriesId = widget.existing?['voucher_series_id']?.toString() ?? '';
    _partyId = src?['party_id']?.toString() ?? '';
    _partyLabel = src?['party']?['name']?.toString() ?? '';
    _godownId = src?['godown_id']?.toString() ?? '';
    _godownLabel = src?['godown']?['name']?.toString() ?? '';
    _posStateCode = src?['place_of_supply_state_code']?.toString() ??
        auth.activeCompany?['state_code']?.toString() ??
        '24';
    _isReverseCharge = widget.existing?['is_reverse_charge'] == true;
    _notesCtrl.text = src?['notes']?.toString() ?? '';

    if (src != null && src['items'] is List && (src['items'] as List).isNotEmpty) {
      _lines = (src['items'] as List).map((raw) {
        final l = raw as Map;
        final item = l['item'] is Map ? l['item'] as Map : const {};
        final unit = l['unit'] is Map ? l['unit'] as Map : const {};
        final hasSplitRates = l.containsKey('igst_rate') ||
            l.containsKey('cgst_rate') ||
            l.containsKey('sgst_rate');
        final igstRate = ErpFormat.toDouble(l['igst_rate']);
        final splitGst = igstRate > 0
            ? igstRate
            : ErpFormat.toDouble(l['cgst_rate']) + ErpFormat.toDouble(l['sgst_rate']);
        final resolvedGst = l.containsKey('gst_rate') && l['gst_rate'] != null
            ? l['gst_rate']
            : (hasSplitRates ? splitGst : (item['gst_rate'] ?? 18));
        return LineDraft(
          itemId: l['item_id']?.toString() ?? '',
          itemLabel: item['name']?.toString() ?? l['item_name']?.toString() ?? '',
          unitId: l['unit_id']?.toString() ?? '',
          unitLabel: unit['symbol']?.toString() ?? l['unit_label']?.toString() ?? '',
          unitAllowDecimal: unit.containsKey('allow_decimal')
              ? unit['allow_decimal'] == true
              : (l.containsKey('unit_allow_decimal')
                  ? l['unit_allow_decimal'] == true
                  : true),
          quantityText: (l['quantity'] ?? 1).toString(),
          rateText: (l['rate'] ?? 0).toString(),
          discountText: (l['discount_percent'] ?? 0).toString(),
          gstText: resolvedGst.toString(),
          batchNo: l['batch_no']?.toString() ?? '',
          mfgDate: l['mfg_date']?.toString().split('T').first ?? '',
          expiryDate: l['expiry_date']?.toString().split('T').first ?? '',
          serialNumbers: l['serial_numbers'] is List
              ? (l['serial_numbers'] as List).map((e) => e.toString()).toList()
              : <String>[],
          trackBatch: item['track_batch'] == true,
          trackSerial: item['track_serial'] == true,
          trackExpiry: item['track_expiry'] == true,
          stockManagementType: item['stock_management_type']?.toString() ?? 'normal',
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
        params: {'voucher_type': 'purchase_bill'},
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

  Future<void> _save({required bool autoPost}) async {
    if (!_formKey.currentState!.validate()) return;
    final auth = ref.read(authProvider);
    final fy = auth.activeFinancialYear;

    final dateErr = ErpValidators.validateDocDateInFy(
      docDate: _docDate,
      fyStartIso: fy?['start_date']?.toString(),
      fyEndIso: fy?['end_date']?.toString(),
      label: 'Bill date',
    );
    if (dateErr != null) {
      showErpSnack(context, dateErr, isError: true);
      return;
    }

    final active = _lines.where((l) => l.itemId.isNotEmpty).toList();
    final lineErr = ErpValidators.validateDocumentLines(
      active.map((l) => l.toValidatorInput()).toList(),
      requireRate: true,
      isInward: true,
      requireSerials: autoPost,
    );
    if (lineErr != null) {
      showErpSnack(context, lineErr, isError: true);
      return;
    }

    setState(() => _saving = true);
    try {
      final payload = {
        if (_seriesId.isNotEmpty) 'voucher_series_id': _seriesId,
        'doc_date': _docDate,
        'party_id': _partyId,
        'godown_id': _godownId,
        'supplier_invoice_no': _supInvNoCtrl.text.trim(),
        'supplier_invoice_date': _supInvDate,
        'place_of_supply_state_code': _posStateCode,
        'is_gst': _isGstEnabled,
        'include_in_gst_reports': _includeInGstReports,
        'is_reverse_charge': _isGstEnabled ? _isReverseCharge : false,
        'financial_year_id': auth.activeFinancialYearId,
        'notes': _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        'auto_post': autoPost,
        'items': active
            .map((l) {
              final p = l.toPayload(godownId: _godownId, includePricing: true);
              if (!_isGstEnabled) p['gst_rate'] = 0;
              return p;
            })
            .toList(),
      };

      final res = _isEdit
          ? await ErpServices.put('/purchase-bills/${widget.existing!['id']}', payload)
          : await ErpServices.post('/purchase-bills', payload);

      if (!mounted) return;
      showErpSnack(
        context,
        autoPost
            ? 'Bill ${res['doc_no'] ?? ''} posted — stock & serials added.'
            : 'Draft bill ${res['doc_no'] ?? ''} saved.',
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _supInvNoCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fy = ref.watch(authProvider).activeFinancialYear;
    final grandTotal = _lines.fold(
        0.0, (s, l) => s + (_isGstEnabled ? l.totalAmount : l.taxableAmount));

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Purchase Bill' : 'New Purchase Bill'),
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
                      isExpanded: true,
                      value: _seriesList.any((s) => s['id'].toString() == _seriesId)
                          ? _seriesId
                          : null,
                      decoration: const InputDecoration(labelText: 'Voucher Series'),
                      items: _seriesList
<<<<<<< HEAD
                          .map((s) => DropdownMenuItem(
                                value: s['id'].toString(),
                                child: Text(
                                  '${s['name']} (${s['prefix']})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
=======
                          .map((s) {
                            final dual = ref.read(authProvider).dualGstModeEnabled;
                            final tag = dual
                                ? (s['is_gst'] == false ? ' [Non-GST]' : ' [GST]')
                                : '';
                            return DropdownMenuItem(
                              value: s['id'].toString(),
                              child: Text('${s['name']} (${s['prefix']})$tag'),
                            );
                          })
>>>>>>> 2674bc2e7317e9114de8588c1ed3a5bb4c544a60
                          .toList(),
                      onChanged: (v) => setState(() => _seriesId = v ?? ''),
                    ),
                    const SizedBox(height: 12),
                    DatePickerField(
                      label: 'Bill Date *',
                      value: _docDate,
                      minDate: ErpFormat.toLocalYmd(fy?['start_date']?.toString()),
                      maxDate: ErpFormat.toLocalYmd(fy?['end_date']?.toString()),
                      onChanged: (d) => setState(() => _docDate = d),
                    ),
                    const SizedBox(height: 12),
                    AsyncPickerField(
                      label: 'Vendor / Supplier *',
                      valueId: _partyId,
                      valueLabel: _partyLabel,
                      fetchOptions: MasterPickers.vendors,
                      quickCreateLabel: 'New Vendor',
                      onQuickCreate: () =>
                          QuickCreateSheets.party(context, defaultType: 'vendor'),
                      onSelected: (opt) => setState(() {
                        _partyId = opt.id;
                        _partyLabel = opt.label;
                        final st = opt.raw['state_code']?.toString();
                        if (st != null && st.isNotEmpty) _posStateCode = st;
                      }),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _supInvNoCtrl,
                            decoration: const InputDecoration(
                                labelText: 'Vendor Invoice # *'),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Vendor invoice # is required.'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DatePickerField(
                            label: 'Vendor Inv Date *',
                            value: _supInvDate,
                            onChanged: (d) => setState(() => _supInvDate = d),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    AsyncPickerField(
                      label: 'Receiving Godown *',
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
                      isExpanded: true,
                      value: kIndianStateCodes.contains(_posStateCode)
                          ? _posStateCode
                          : null,
                      decoration:
                          const InputDecoration(labelText: 'Place of Supply *'),
                      items: kIndianStates
                          .map((s) => DropdownMenuItem(
                                value: s.code,
                                child: Text(
                                  s.label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _posStateCode = v ?? '24'),
                    ),
                    const SizedBox(height: 6),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Reverse Charge (RCM)',
                          style: TextStyle(fontSize: 13.5)),
                      value: _isReverseCharge,
                      onChanged: (v) => setState(() => _isReverseCharge = v),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text('Inward Items',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            LineItemsEditor(
              lines: _lines,
              mode: 'inward',
              isPurchase: true,
              defaultGodownId: _godownId,
              defaultGodownLabel: _godownLabel,
              disableGst: !_isGstEnabled,
              onChanged: () => setState(() {}),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Flexible(
                      child: Text(
                        'Estimated Total',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      ErpFormat.currency(grandTotal),
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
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
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving ? null : () => _save(autoPost: false),
                  child: Text(_isEdit ? 'Update Draft' : 'Save Draft'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: _saving ? null : () => _save(autoPost: true),
                  child: Text(_saving ? 'Saving…' : 'Save & Post'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
