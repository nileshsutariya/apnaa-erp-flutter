import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/network/api_client.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../core/validators/erp_validators.dart';
import '../services/erp_services.dart';
import '../services/master_pickers.dart';
import 'async_picker_field.dart';
import 'quick_create_sheets.dart';
import 'serial_selector_sheet.dart';
import 'ui_kit.dart';

class LineDraft {
  String itemId;
  String itemLabel;
  String unitId;
  String unitLabel;
  bool unitAllowDecimal;
  String quantityText;
  String rateText;
  String discountText;
  String gstText;
  String batchNo;
  String mfgDate;
  String expiryDate;
  List<String> serialNumbers;
  bool trackInventory;
  bool trackBatch;
  bool trackSerial;
  bool trackExpiry;
  String stockManagementType;
  int? shelfLifeDays;
  String? salesInvoiceItemId;
  String? purchaseBillItemId;

  LineDraft({
    this.itemId = '',
    this.itemLabel = '',
    this.unitId = '',
    this.unitLabel = '',
    this.unitAllowDecimal = true,
    this.quantityText = '1',
    this.rateText = '0',
    this.discountText = '0',
    this.gstText = '18',
    this.batchNo = '',
    this.mfgDate = '',
    this.expiryDate = '',
    this.serialNumbers = const [],
    this.trackInventory = true,
    this.trackBatch = false,
    this.trackSerial = false,
    this.trackExpiry = false,
    this.stockManagementType = 'normal',
    this.shelfLifeDays,
    this.salesInvoiceItemId,
    this.purchaseBillItemId,
  });

  bool get isBatch =>
      trackBatch || stockManagementType == 'batch' || stockManagementType == 'lot';

  bool get isSerial => trackSerial || stockManagementType == 'serial';

  double get quantity => double.tryParse(quantityText) ?? 0;
  double get rate => double.tryParse(rateText) ?? 0;
  double get discountPercent => double.tryParse(discountText) ?? 0;
  double get gstRate => double.tryParse(gstText) ?? 0;

  double get taxableAmount {
    final gross = quantity * rate;
    return gross - (gross * discountPercent / 100);
  }

  double get gstAmount => taxableAmount * gstRate / 100;
  double get totalAmount => taxableAmount + gstAmount;

  ErpLineInput toValidatorInput() => ErpLineInput(
        itemId: itemId,
        itemLabel: itemLabel,
        unitId: unitId,
        unitLabel: unitLabel,
        unitAllowDecimal: unitAllowDecimal,
        quantity: quantity,
        rate: rate,
        discountPercent: discountPercent,
        gstRate: gstRate,
        batchNo: batchNo,
        mfgDate: mfgDate,
        expiryDate: expiryDate,
        serialNumbers: serialNumbers,
        trackInventory: trackInventory,
        trackBatch: trackBatch,
        trackSerial: trackSerial,
        trackExpiry: trackExpiry,
        stockManagementType: stockManagementType,
        shelfLifeDays: shelfLifeDays,
      );

  Map<String, dynamic> toPayload({String? godownId, bool includePricing = true}) {
    return {
      'item_id': itemId,
      'quantity': quantity,
      'unit_id': unitId,
      if (godownId != null && godownId.isNotEmpty) 'godown_id': godownId,
      if (includePricing) 'rate': rate,
      if (includePricing) 'discount_percent': discountPercent,
      if (includePricing) 'gst_rate': gstRate,
      if (batchNo.trim().isNotEmpty) 'batch_no': batchNo.trim(),
      if (mfgDate.trim().isNotEmpty) 'mfg_date': mfgDate.trim(),
      if (expiryDate.trim().isNotEmpty) 'expiry_date': expiryDate.trim(),
      if (serialNumbers.isNotEmpty) 'serial_numbers': serialNumbers,
      if (salesInvoiceItemId != null) 'sales_invoice_item_id': salesInvoiceItemId,
      if (purchaseBillItemId != null) 'purchase_bill_item_id': purchaseBillItemId,
    };
  }
}

class LineItemsEditor extends StatefulWidget {
  final List<LineDraft> lines;
  final VoidCallback onChanged;
  final String mode; // 'outward' | 'inward' | 'order'
  final String? defaultGodownId;
  final String? defaultGodownLabel;
  final String? partyId;
  final bool showRateAndTax;
  final bool showBatchAndSerial;
  final bool isPurchase;
  final bool disableGst;

  const LineItemsEditor({
    super.key,
    required this.lines,
    required this.onChanged,
    this.mode = 'outward',
    this.defaultGodownId,
    this.defaultGodownLabel,
    this.partyId,
    this.showRateAndTax = true,
    this.showBatchAndSerial = true,
    this.isPurchase = false,
    this.disableGst = false,
  });

  @override
  State<LineItemsEditor> createState() => _LineItemsEditorState();
}

class _LineItemsEditorState extends State<LineItemsEditor> {
  final _barcodeCtrl = TextEditingController();
  final Map<int, List<Map<String, dynamic>>> _batchesByLine = {};
  bool _scanning = false;

  @override
  void dispose() {
    _barcodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookupBarcode() async {
    final code = _barcodeCtrl.text.trim();
    if (code.isEmpty) return;
    setState(() => _scanning = true);
    try {
      final item = await ErpServices.lookupBarcode(code);
      if (!mounted) return;
      _barcodeCtrl.clear();
      final rate = widget.isPurchase
          ? ErpFormat.toDouble(item['standard_purchase_rate'])
          : ErpFormat.toDouble(item['standard_sale_rate']);
      final newLine = LineDraft(
        itemId: item['id'].toString(),
        itemLabel: item['name']?.toString() ?? '',
        unitId: item['base_unit_id']?.toString() ?? '',
        unitLabel: item['base_unit']?['symbol']?.toString() ??
            item['base_unit_symbol']?.toString() ??
            '',
        unitAllowDecimal: item['base_unit'] != null
            ? item['base_unit']['allow_decimal'] == true
            : true,
        rateText: rate.toString(),
        gstText: (item['gst_rate'] ?? 18).toString(),
        trackInventory: item['track_inventory'] != false,
        trackBatch: item['track_batch'] == true,
        trackSerial: item['track_serial'] == true,
        trackExpiry: item['track_expiry'] == true,
        stockManagementType: item['stock_management_type']?.toString() ?? 'normal',
        shelfLifeDays: item['shelf_life_days'] as int?,
      );
      final emptyIdx = widget.lines.indexWhere((l) => l.itemId.isEmpty);
      if (emptyIdx >= 0) {
        widget.lines[emptyIdx] = newLine;
        _loadBatches(emptyIdx, newLine.itemId);
      } else {
        widget.lines.add(newLine);
        _loadBatches(widget.lines.length - 1, newLine.itemId);
      }
      widget.onChanged();
      showErpSnack(context, 'Added "${newLine.itemLabel}" via barcode.');
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _loadBatches(int idx, String itemId) async {
    if (widget.mode != 'outward' ||
        itemId.isEmpty ||
        widget.defaultGodownId == null ||
        widget.defaultGodownId!.isEmpty) {
      return;
    }
    try {
      final list = await ErpServices.itemBatches(
        itemId,
        godownId: widget.defaultGodownId,
        status: 'in_stock',
      );
      if (!mounted) return;
      setState(() => _batchesByLine[idx] = list);
    } catch (_) {}
  }

  Future<void> _showPricingInsights(LineDraft line) async {
    if (line.itemId.isEmpty) return;
    try {
      final data = await ErpServices.itemPricingInsights(
        line.itemId,
        partyId: widget.partyId,
      );
      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (_) => Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pricing Insights — ${line.itemLabel}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              if (data['last_party_rates'] is List &&
                  (data['last_party_rates'] as List).isNotEmpty) ...[
                const Text(
                  'Last Rates to This Customer:',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                for (final r in (data['last_party_rates'] as List).take(3))
                  Text(
                    '• ${ErpFormat.currency(ErpFormat.toDouble(r['rate']))} on ${ErpFormat.date(r['doc_date']?.toString())} (${r['doc_no'] ?? ''})',
                    style: const TextStyle(fontSize: 13),
                  ),
                const SizedBox(height: 10),
              ],
              if (data['lowest_other_rate'] != null)
                Text(
                  'Lowest Rate to Others: ${ErpFormat.currency(ErpFormat.toDouble(data['lowest_other_rate']))}',
                  style: const TextStyle(fontSize: 13),
                ),
              if (data['last_purchase_rate'] != null)
                Text(
                  'Last Inward Cost: ${ErpFormat.currency(ErpFormat.toDouble(data['last_purchase_rate']))}',
                  style: const TextStyle(fontSize: 13),
                ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    }
  }

  Map<String, int> _usedSerialsOnOtherLines(int currentIdx) {
    final cur = widget.lines[currentIdx];
    final used = <String, int>{};
    if (cur.itemId.isEmpty) return used;
    for (var i = 0; i < widget.lines.length; i++) {
      if (i == currentIdx || widget.lines[i].itemId != cur.itemId) continue;
      for (final sn in widget.lines[i].serialNumbers) {
        if (sn.isNotEmpty) used.putIfAbsent(sn, () => i + 1);
      }
    }
    return used;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showBatchAndSerial)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _barcodeCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Scan or enter Barcode / SKU…',
                      prefixIcon: Icon(Icons.qr_code_scanner, size: 18),
                    ),
                    onSubmitted: (_) => _lookupBarcode(),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _scanning ? null : _lookupBarcode,
                  child: Text(_scanning ? '…' : 'Lookup'),
                ),
              ],
            ),
          ),
        for (var i = 0; i < widget.lines.length; i++) ...[
          _buildLineCard(i, widget.lines[i]),
          const SizedBox(height: 10),
        ],
        OutlinedButton.icon(
          onPressed: () {
            widget.lines.add(LineDraft());
            widget.onChanged();
          },
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add Item Line'),
        ),
      ],
    );
  }

  Widget _buildLineCard(int idx, LineDraft line) {
    final batches = _batchesByLine[idx] ?? const [];
    final reqSerialCount = line.quantity > 0 ? line.quantity.round() : 0;
    final serialCount = line.serialNumbers.length;
    final serialOk = reqSerialCount > 0 && serialCount == reqSerialCount;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Line ${idx + 1}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const Spacer(),
                if (widget.showRateAndTax && !widget.isPurchase && line.itemId.isNotEmpty)
                  IconButton(
                    tooltip: 'Pricing Insights',
                    icon: const Icon(Icons.insights_outlined, size: 19, color: AppColors.primary),
                    onPressed: () => _showPricingInsights(line),
                  ),
                if (widget.lines.length > 1)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.rose600),
                    onPressed: () {
                      widget.lines.removeAt(idx);
                      widget.onChanged();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 8),
            AsyncPickerField(
              label: 'Item *',
              valueId: line.itemId,
              valueLabel: line.itemLabel,
              fetchOptions: MasterPickers.items,
              quickCreateLabel: 'New Item',
              onQuickCreate: () => QuickCreateSheets.item(context),
              onSelected: (opt) {
                final raw = opt.raw;
                final rate = widget.isPurchase
                    ? ErpFormat.toDouble(raw['standard_purchase_rate'])
                    : ErpFormat.toDouble(raw['standard_sale_rate']);
                setState(() {
                  line.itemId = opt.id;
                  line.itemLabel = opt.label;
                  line.unitId = raw['base_unit_id']?.toString() ?? line.unitId;
                  line.unitLabel = raw['base_unit']?['symbol']?.toString() ??
                      raw['base_unit_symbol']?.toString() ??
                      line.unitLabel;
                  if (raw['base_unit'] is Map) {
                    line.unitAllowDecimal = raw['base_unit']['allow_decimal'] == true;
                  }
                  line.rateText = rate.toString();
                  line.gstText = (raw['gst_rate'] ?? 18).toString();
                  line.trackInventory = raw['track_inventory'] != false;
                  line.trackBatch = raw['track_batch'] == true;
                  line.trackSerial = raw['track_serial'] == true;
                  line.trackExpiry = raw['track_expiry'] == true;
                  line.stockManagementType =
                      raw['stock_management_type']?.toString() ?? 'normal';
                  line.shelfLifeDays = raw['shelf_life_days'] as int?;
                  line.batchNo = '';
                  line.serialNumbers = [];
                });
                _loadBatches(idx, opt.id);
                widget.onChanged();
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Builder(
                    builder: (context) {
                      final allowDecimal = line.unitAllowDecimal && !line.isSerial;
                      return TextFormField(
                        key: ValueKey(
                            'qty-$idx-${line.itemId}-${line.unitId}-$allowDecimal'),
                        initialValue: line.quantityText,
                        keyboardType: TextInputType.numberWithOptions(
                          decimal: allowDecimal,
                        ),
                        inputFormatters: [
                          allowDecimal
                              ? FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d{0,4}'),
                                )
                              : FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(labelText: 'Qty *'),
                        validator: (v) {
                          final q = double.tryParse(v ?? '') ?? 0;
                          if (q <= 0) return 'Required';
                          if (!allowDecimal && !ErpValidators.isWholeNumber(q)) {
                            return 'Whole # only';
                          }
                          return null;
                        },
                        onChanged: (v) {
                          line.quantityText = v;
                          widget.onChanged();
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: AsyncPickerField(
                    label: 'Unit *',
                    valueId: line.unitId,
                    valueLabel: line.unitLabel,
                    fetchOptions: MasterPickers.units,
                    quickCreateLabel: 'New Unit',
                    onQuickCreate: () => QuickCreateSheets.unit(context),
                    onSelected: (opt) {
                      setState(() {
                        line.unitId = opt.id;
                        line.unitLabel = opt.label;
                        line.unitAllowDecimal = opt.raw['allow_decimal'] == true;
                      });
                      widget.onChanged();
                    },
                  ),
                ),
              ],
            ),
            if (widget.showRateAndTax) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      key: ValueKey('rate-$idx-${line.itemId}'),
                      initialValue: line.rateText,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Rate'),
                      onChanged: (v) {
                        line.rateText = v;
                        widget.onChanged();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      key: ValueKey('disc-$idx-${line.itemId}'),
                      initialValue: line.discountText,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Disc %'),
                      onChanged: (v) {
                        line.discountText = v;
                        widget.onChanged();
                      },
                    ),
                  ),
                  if (!widget.disableGst) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        key: ValueKey('gst-$idx-${line.itemId}'),
                        initialValue: line.gstText,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'GST %'),
                        onChanged: (v) {
                          line.gstText = v;
                          widget.onChanged();
                        },
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Line Total: ${ErpFormat.currency(widget.disableGst ? line.taxableAmount : line.totalAmount)}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink700,
                  ),
                ),
              ),
            ],
            if (widget.showBatchAndSerial && (line.isBatch || line.isSerial)) ...[
              const SizedBox(height: 10),
              const Divider(),
              const SizedBox(height: 10),
              if (line.isBatch) ...[
                if (widget.mode == 'outward' && batches.isNotEmpty)
                  DropdownButtonFormField<String>(
                    value: batches.any((b) => b['batch_no']?.toString() == line.batchNo)
                        ? line.batchNo
                        : null,
                    decoration: const InputDecoration(labelText: 'Batch / Lot # *'),
                    items: batches
                        .map(
                          (b) => DropdownMenuItem(
                            value: b['batch_no'].toString(),
                            child: Text(
                              '${b['batch_no']} (Avail: ${b['quantity_on_hand']})',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      setState(() {
                        line.batchNo = v ?? '';
                        line.serialNumbers = [];
                      });
                      widget.onChanged();
                    },
                  )
                else
                  TextFormField(
                    initialValue: line.batchNo,
                    decoration: const InputDecoration(labelText: 'Batch / Lot # *'),
                    onChanged: (v) {
                      line.batchNo = v;
                      if (widget.mode == 'outward') line.serialNumbers = [];
                      widget.onChanged();
                    },
                  ),
                if (widget.mode == 'inward' && line.trackExpiry) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DatePickerField(
                          label: 'Mfg Date',
                          value: line.mfgDate,
                          onChanged: (d) {
                            setState(() => line.mfgDate = d);
                            widget.onChanged();
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DatePickerField(
                          label: 'Expiry Date *',
                          value: line.expiryDate,
                          onChanged: (d) {
                            setState(() => line.expiryDate = d);
                            widget.onChanged();
                          },
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
              ],
              if (line.isSerial) ...[
                InkWell(
                  onTap: () async {
                    if (line.itemId.isEmpty) {
                      showErpSnack(context, 'Select an item first.', isError: true);
                      return;
                    }
                    if (widget.mode == 'outward') {
                      if (widget.defaultGodownId == null ||
                          widget.defaultGodownId!.isEmpty) {
                        showErpSnack(context, 'Select a godown first.', isError: true);
                        return;
                      }
                      final res = await showOutwardSerialSelectorSheet(
                        context,
                        itemId: line.itemId,
                        itemName: line.itemLabel,
                        godownId: widget.defaultGodownId!,
                        godownName: widget.defaultGodownLabel,
                        batchNo: line.batchNo.isEmpty ? null : line.batchNo,
                        quantity: line.quantity,
                        initialSelected: line.serialNumbers,
                        usedOnOtherLines: _usedSerialsOnOtherLines(idx),
                      );
                      if (res != null) {
                        setState(() => line.serialNumbers = res);
                        widget.onChanged();
                      }
                    } else {
                      final res = await showInwardSerialEntrySheet(
                        context,
                        itemName: line.itemLabel,
                        quantity: line.quantity,
                        initialSerials: line.serialNumbers,
                      );
                      if (res != null) {
                        setState(() => line.serialNumbers = res);
                        widget.onChanged();
                      }
                    }
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: serialOk ? AppColors.emerald50 : AppColors.amber50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: serialOk ? AppColors.emerald200 : AppColors.amber200,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.tag,
                          size: 18,
                          color: serialOk ? AppColors.emerald600 : AppColors.amber700,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            widget.mode == 'outward'
                                ? 'Select Serials ($serialCount/$reqSerialCount)'
                                : 'Enter Serials ($serialCount/$reqSerialCount)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: serialOk ? AppColors.emerald600 : AppColors.amber700,
                            ),
                          ),
                        ),
                        const Icon(Icons.chevron_right, size: 18),
                      ],
                    ),
                  ),
                ),
                if (line.serialNumbers.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: line.serialNumbers
                        .take(5)
                        .map(
                          (sn) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.scaffoldBg,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Text(
                              sn,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ],
          ],
        ),
      ),
    );
  }
}
