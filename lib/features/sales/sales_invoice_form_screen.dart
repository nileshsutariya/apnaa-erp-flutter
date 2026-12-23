import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/indian_states.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/validators/erp_validators.dart';
import '../../providers/auth_provider.dart';
import '../../services/erp_services.dart';
import '../../services/master_pickers.dart';
import '../../widgets/async_picker_field.dart';
import '../../widgets/line_items_editor.dart';
import '../../widgets/quick_create_sheets.dart';
import '../../widgets/ui_kit.dart';

class SalesInvoiceFormScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic>? existing;
  final Map<String, dynamic>? prefill;

  const SalesInvoiceFormScreen({super.key, this.existing, this.prefill});

  @override
  ConsumerState<SalesInvoiceFormScreen> createState() =>
      _SalesInvoiceFormScreenState();
}

class _SalesInvoiceFormScreenState
    extends ConsumerState<SalesInvoiceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _notesCtrl = TextEditingController();
  final _discBeforeCtrl = TextEditingController(text: '0');
  final _discAfterCtrl = TextEditingController(text: '0');

  List<Map<String, dynamic>> _seriesList = const [];
  List<Map<String, dynamic>> _cashBankAccounts = const [];

  String _seriesId = '';
  late String _docDate;
  String _partyId = '';
  String _partyLabel = '';
  String _godownId = '';
  String _godownLabel = '';
  String _posStateCode = '24';
  String _invoiceType = 'tax_invoice';
  String _discBeforeType = 'percent';
  String _discAfterType = 'percent';
  String? _salesOrderId;
  bool _autoRoundOff = true;

  bool _isPaymentReceived = false;
  String _depositAccountId = '';
  String _paymentMode = 'cash';
  final _paymentAmtCtrl = TextEditingController();
  final _paymentRefCtrl = TextEditingController();

  Map<String, dynamic>? _partySummary;
  late List<LineDraft> _lines;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authProvider);
    final src = widget.existing ?? widget.prefill;
    _docDate = widget.existing?['doc_date'] != null
        ? widget.existing!['doc_date'].toString().substring(0, 10)
        : auth.defaultDocDate;
    _seriesId = widget.existing?['voucher_series_id']?.toString() ?? '';
    _partyId = src?['party_id']?.toString() ?? '';
    _partyLabel = src?['party']?['name']?.toString() ?? '';
    _godownId = src?['godown_id']?.toString() ?? '';
    _godownLabel = src?['godown']?['name']?.toString() ?? '';
    _posStateCode = src?['place_of_supply_state_code']?.toString() ??
        auth.activeCompany?['state_code']?.toString() ??
        '24';
    _invoiceType = widget.existing?['invoice_type']?.toString() ?? 'tax_invoice';
    _salesOrderId = widget.prefill?['sales_order_id']?.toString() ??
        widget.existing?['sales_order_id']?.toString();
    _notesCtrl.text = src?['notes']?.toString() ?? '';
    _discBeforeCtrl.text =
        (widget.existing?['discount_before_tax_value'] ?? 0).toString();
    _discAfterCtrl.text =
        (widget.existing?['discount_after_tax_value'] ?? 0).toString();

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
          serialNumbers: l['serial_numbers'] is List
              ? (l['serial_numbers'] as List).map((e) => e.toString()).toList()
              : <String>[],
          trackBatch: item['track_batch'] == true,
          trackSerial: item['track_serial'] == true,
          stockManagementType: item['stock_management_type']?.toString() ?? 'normal',
        );
      }).toList();
    } else {
      _lines = [LineDraft()];
    }

    _bootstrapPickers();
    if (_partyId.isNotEmpty) _loadPartySummary(_partyId);
  }

  Future<void> _bootstrapPickers() async {
    try {
      final series = await ErpServices.list(
        '/voucher-series',
        params: {'voucher_type': 'sales_invoice'},
      );
      final godowns = await ErpServices.list('/godowns');
      final coa = await ErpServices.list('/chart-of-accounts', params: {'per_page': 100});
      final cb = coa
          .where((a) =>
              a['account_type'] == 'cash' ||
              a['account_type'] == 'bank' ||
              a['is_bank_account'] == true)
          .toList();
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
        _cashBankAccounts = cb;
        if (_depositAccountId.isEmpty && cb.isNotEmpty) {
          _depositAccountId = cb.first['id'].toString();
        }
      });
    } catch (_) {}
  }

  Future<void> _loadPartySummary(String partyId) async {
    try {
      final res = await ErpServices.partyOutstandingSummary(partyId);
      if (mounted) setState(() => _partySummary = res);
    } catch (_) {}
  }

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

  ({
    double taxable,
    double totalGst,
    double cgst,
    double sgst,
    double igst,
    double roundOff,
    double grandTotal,
  }) _computeSummary() {
    final isGst = _isGstEnabled;
    final compState = ref.read(authProvider).activeCompany?['state_code']?.toString();
    final isInterstate =
        compState != null && compState.isNotEmpty && compState != _posStateCode;

    final rawTaxable = _lines.fold(0.0, (s, l) => s + l.taxableAmount);
    final rawGst = isGst ? _lines.fold(0.0, (s, l) => s + l.gstAmount) : 0.0;

    final bVal = double.tryParse(_discBeforeCtrl.text) ?? 0;
    final bDisc = _discBeforeType == 'percent' ? rawTaxable * bVal / 100 : bVal;
    final afterBeforeTax = (rawTaxable - bDisc).clamp(0.0, double.infinity);

    final scale = rawTaxable > 0 ? (afterBeforeTax / rawTaxable) : 1.0;
    final scaledGst = rawGst * scale;

    final aVal = double.tryParse(_discAfterCtrl.text) ?? 0;
    final preAfterTotal = afterBeforeTax + scaledGst;
    final aDisc = _discAfterType == 'percent' ? preAfterTotal * aVal / 100 : aVal;
    final net = (preAfterTotal - aDisc).clamp(0.0, double.infinity);

    final rounded = _autoRoundOff ? net.roundToDouble() : net;
    final roundOff = _autoRoundOff ? (rounded - net) : 0.0;

    return (
      taxable: afterBeforeTax,
      totalGst: scaledGst,
      cgst: isInterstate ? 0.0 : scaledGst / 2,
      sgst: isInterstate ? 0.0 : scaledGst / 2,
      igst: isInterstate ? scaledGst : 0.0,
      roundOff: roundOff,
      grandTotal: rounded,
    );
  }

  Future<void> _save({required bool autoPost}) async {
    if (!_formKey.currentState!.validate()) return;
    final auth = ref.read(authProvider);
    final fy = auth.activeFinancialYear;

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

    final active = _lines.where((l) => l.itemId.isNotEmpty).toList();
    final lineErr = ErpValidators.validateDocumentLines(
      active.map((l) => l.toValidatorInput()).toList(),
      requireRate: true,
      isInward: false,
      requireSerials: autoPost || _isPaymentReceived,
    );
    if (lineErr != null) {
      showErpSnack(context, lineErr, isError: true);
      return;
    }

    final summary = _computeSummary();
    if (_isPaymentReceived) {
      if (_depositAccountId.isEmpty) {
        showErpSnack(context, 'Select a Deposit To account.', isError: true);
        return;
      }
      final pAmt = double.tryParse(_paymentAmtCtrl.text) ?? 0;
      if (pAmt <= 0) {
        showErpSnack(context, 'Enter a valid received payment amount.', isError: true);
        return;
      }
      if (pAmt > summary.grandTotal + 0.01) {
        showErpSnack(
          context,
          'Total payment received cannot exceed invoice grand total.',
          isError: true,
        );
        return;
      }
    }

    setState(() => _saving = true);
    try {
      final payload = {
        'voucher_series_id': _seriesId,
        'doc_date': _docDate,
        'party_id': _partyId,
        'financial_year_id': auth.activeFinancialYearId,
        if (_salesOrderId != null) 'sales_order_id': _salesOrderId,
        'godown_id': _godownId,
        'place_of_supply_state_code': _posStateCode,
        'invoice_type': _isGstEnabled ? _invoiceType : 'bill_of_supply',
        'is_gst': _isGstEnabled,
        'include_in_gst_reports': _includeInGstReports,
        'discount_before_tax_type': _discBeforeType,
        'discount_before_tax_value': double.tryParse(_discBeforeCtrl.text) ?? 0,
        'discount_after_tax_type': _discAfterType,
        'discount_after_tax_value': double.tryParse(_discAfterCtrl.text) ?? 0,
        'round_off': summary.roundOff,
        'notes': _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        'is_payment_received': _isPaymentReceived,
        'payments': _isPaymentReceived
            ? [
                {
                  'deposit_to_account_id': _depositAccountId,
                  'payment_mode': _paymentMode,
                  'reference_no': _paymentRefCtrl.text.trim().isEmpty
                      ? null
                      : _paymentRefCtrl.text.trim(),
                  'amount': double.parse(_paymentAmtCtrl.text),
                }
              ]
            : const [],
        'auto_post': autoPost || _isPaymentReceived,
        'items': active
            .map((l) {
              final p = l.toPayload(godownId: _godownId, includePricing: true);
              if (!_isGstEnabled) p['gst_rate'] = 0;
              return p;
            })
            .toList(),
      };

      final res = _isEdit
          ? await ErpServices.put('/sales-invoices/${widget.existing!['id']}', payload)
          : await ErpServices.post('/sales-invoices', payload);

      if (!mounted) return;
      if (res['credit_warning'] is Map &&
          res['credit_warning']['reasons'] is List) {
        showErpSnack(
          context,
          (res['credit_warning']['reasons'] as List).join(' '),
          isWarning: true,
        );
      } else {
        showErpSnack(
          context,
          'Invoice ${res['doc_no'] ?? ''} ${autoPost ? 'posted' : 'saved'}!',
        );
      }
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    _discBeforeCtrl.dispose();
    _discAfterCtrl.dispose();
    _paymentAmtCtrl.dispose();
    _paymentRefCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fy = ref.watch(authProvider).activeFinancialYear;
    final summary = _computeSummary();

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Sales Invoice' : 'New Sales Invoice'),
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
                      decoration: const InputDecoration(labelText: 'Voucher Series *'),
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
                      label: 'Invoice Date *',
                      value: _docDate,
                      minDate: ErpFormat.toLocalYmd(fy?['start_date']?.toString()),
                      maxDate: ErpFormat.toLocalYmd(fy?['end_date']?.toString()),
                      onChanged: (d) => setState(() => _docDate = d),
                    ),
                    const SizedBox(height: 12),
                    AsyncPickerField(
                      label: 'Customer *',
                      valueId: _partyId,
                      valueLabel: _partyLabel,
                      fetchOptions: MasterPickers.customers,
                      quickCreateLabel: 'New Customer',
                      onQuickCreate: () =>
                          QuickCreateSheets.party(context, defaultType: 'customer'),
                      onSelected: (opt) {
                        setState(() {
                          _partyId = opt.id;
                          _partyLabel = opt.label;
                          final st = opt.raw['state_code']?.toString();
                          if (st != null && st.isNotEmpty) _posStateCode = st;
                        });
                        _loadPartySummary(opt.id);
                      },
                    ),
                    if (_partySummary != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Outstanding: ${ErpFormat.currency(ErpFormat.toDouble(_partySummary!['outstanding_amount']))} • Open Bills: ${_partySummary!['open_invoices_count'] ?? 0}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    AsyncPickerField(
                      label: 'Dispatch Godown *',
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
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: kIndianStateCodes.contains(_posStateCode)
                                ? _posStateCode
                                : null,
                            decoration: const InputDecoration(
                                labelText: 'Place of Supply *'),
                            items: kIndianStates
                                .map((s) => DropdownMenuItem(
                                      value: s.code,
                                      child: Text(
                                        s.label,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ))
                                .toList(),
                            onChanged: (v) =>
                                setState(() => _posStateCode = v ?? '24'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: const {
                              'tax_invoice',
                              'bill_of_supply',
                              'export',
                              'sez',
                            }.contains(_invoiceType)
                                ? _invoiceType
                                : 'tax_invoice',
                            decoration:
                                const InputDecoration(labelText: 'Invoice Type'),
                            items: const [
                              DropdownMenuItem(
                                value: 'tax_invoice',
                                child: Text(
                                  'Tax Invoice',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              DropdownMenuItem(
                                value: 'bill_of_supply',
                                child: Text(
                                  'Bill of Supply',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              DropdownMenuItem(
                                value: 'export',
                                child: Text(
                                  'Export',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              DropdownMenuItem(
                                value: 'sez',
                                child: Text(
                                  'SEZ',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                            onChanged: (v) =>
                                setState(() => _invoiceType = v ?? 'tax_invoice'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text('Line Items',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            LineItemsEditor(
              lines: _lines,
              mode: 'outward',
              defaultGodownId: _godownId,
              defaultGodownLabel: _godownLabel,
              partyId: _partyId,
              disableGst: !_isGstEnabled,
              onChanged: () => setState(() {}),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('SUMMARY & DISCOUNTS',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink500)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _discBeforeCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                                labelText: 'Before-Tax Disc'),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 8),
                        DropdownButton<String>(
                          value: _discBeforeType,
                          items: const [
                            DropdownMenuItem(value: 'percent', child: Text('%')),
                            DropdownMenuItem(value: 'fixed', child: Text('₹')),
                          ],
                          onChanged: (v) => setState(
                              () => _discBeforeType = v ?? 'percent'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Auto Round Off',
                          style: TextStyle(fontSize: 13.5)),
                      value: _autoRoundOff,
                      onChanged: (v) => setState(() => _autoRoundOff = v),
                    ),
                    const Divider(),
                    const SizedBox(height: 8),
                    _sumRow('Taxable Amount', summary.taxable),
                    if (summary.cgst > 0) _sumRow('CGST', summary.cgst),
                    if (summary.sgst > 0) _sumRow('SGST', summary.sgst),
                    if (summary.igst > 0) _sumRow('IGST', summary.igst),
                    if (summary.roundOff.abs() > 0.001)
                      _sumRow('Round Off', summary.roundOff),
                    const Divider(),
                    _sumRow('Grand Total', summary.grandTotal, bold: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Payment Received Now?',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      value: _isPaymentReceived,
                      onChanged: (v) {
                        setState(() {
                          _isPaymentReceived = v;
                          if (v && _paymentAmtCtrl.text.isEmpty) {
                            _paymentAmtCtrl.text =
                                summary.grandTotal.toStringAsFixed(2);
                          }
                        });
                      },
                    ),
                    if (_isPaymentReceived) ...[
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: _cashBankAccounts
                                .any((a) => a['id'].toString() == _depositAccountId)
                            ? _depositAccountId
                            : null,
                        decoration:
                            const InputDecoration(labelText: 'Deposit To *'),
                        items: _cashBankAccounts
                            .map((a) => DropdownMenuItem(
                                  value: a['id'].toString(),
                                  child: Text(
                                    a['name']?.toString() ?? '',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _depositAccountId = v ?? ''),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              isExpanded: true,
                              value: const {
                                'cash',
                                'upi',
                                'bank_transfer',
                                'cheque',
                                'card',
                              }.contains(_paymentMode)
                                  ? _paymentMode
                                  : 'cash',
                              decoration:
                                  const InputDecoration(labelText: 'Mode'),
                              items: const [
                                DropdownMenuItem(
                                    value: 'cash',
                                    child: Text('Cash',
                                        overflow: TextOverflow.ellipsis)),
                                DropdownMenuItem(
                                    value: 'upi',
                                    child: Text('UPI',
                                        overflow: TextOverflow.ellipsis)),
                                DropdownMenuItem(
                                    value: 'bank_transfer',
                                    child: Text('Bank Transfer',
                                        overflow: TextOverflow.ellipsis)),
                                DropdownMenuItem(
                                    value: 'cheque',
                                    child: Text('Cheque',
                                        overflow: TextOverflow.ellipsis)),
                                DropdownMenuItem(
                                    value: 'card',
                                    child: Text('Card',
                                        overflow: TextOverflow.ellipsis)),
                              ],
                              onChanged: (v) =>
                                  setState(() => _paymentMode = v ?? 'cash'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: _paymentAmtCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration:
                                  const InputDecoration(labelText: 'Amount *'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _paymentRefCtrl,
                        decoration: const InputDecoration(
                            labelText: 'Reference / UTR / Cheque #'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Notes / Terms'),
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

  Widget _sumRow(String label, double val, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                fontSize: bold ? 15 : 13,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            ErpFormat.currency(val),
            style: TextStyle(
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              fontSize: bold ? 16 : 13,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
