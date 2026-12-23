import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/formatters.dart';
import '../../core/validators/erp_validators.dart';
import '../../providers/auth_provider.dart';
import '../../services/erp_services.dart';
import '../../services/master_pickers.dart';
import '../../widgets/async_picker_field.dart';
import '../../widgets/ui_kit.dart';

class ItemsScreen extends ConsumerStatefulWidget {
  const ItemsScreen({super.key});

  @override
  ConsumerState<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends ConsumerState<ItemsScreen> {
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
      final rows = await ErpServices.list('/items', params: {
        if (_search.isNotEmpty) 'search': _search,
        'per_page': 50,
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
    final auth = ref.watch(authProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Items & Services')),
      floatingActionButton: auth.can('item.create')
          ? FloatingActionButton.extended(
              onPressed: () async {
                final ok = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const ItemFormScreen()),
                );
                if (ok == true) _load();
              },
              icon: const Icon(Icons.add),
              label: const Text('New Item'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search item name, SKU or barcode…',
                prefixIcon: Icon(Icons.search, size: 18),
              ),
              onSubmitted: (v) {
                _search = v.trim();
                _load();
              },
              onChanged: (v) => _search = v.trim(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _rows.isEmpty
                    ? const EmptyStateView(
                        icon: Icons.inventory_2_outlined,
                        title: 'No items found',
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 88),
                          itemCount: _rows.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final it = _rows[i];
                            return Card(
                              child: ListTile(
                                onTap: () async {
                                  final ok = await Navigator.push<bool>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ItemFormScreen(existing: it),
                                    ),
                                  );
                                  if (ok == true) _load();
                                },
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        it['name']?.toString() ?? '—',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                    Text(
                                      ErpFormat.currency(ErpFormat.toDouble(
                                          it['standard_sale_rate'])),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ],
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${ErpFormat.titleize(it['stock_management_type']?.toString())} • GST ${it['gst_rate'] ?? 0}%',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                      StatusBadge(
                                          status: it['item_type']?.toString() ??
                                              'goods'),
                                    ],
                                  ),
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

class ItemFormScreen extends StatefulWidget {
  final Map<String, dynamic>? existing;
  const ItemFormScreen({super.key, this.existing});

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _barcodeCtrl = TextEditingController();
  final _hsnCtrl = TextEditingController();
  final _saleRateCtrl = TextEditingController(text: '0');
  final _purchaseRateCtrl = TextEditingController(text: '0');
  final _gstCtrl = TextEditingController(text: '18');
  final _cessCtrl = TextEditingController(text: '0');
  final _minStockCtrl = TextEditingController(text: '0');
  final _reorderCtrl = TextEditingController(text: '0');
  final _maxStockCtrl = TextEditingController(text: '0');

  String _itemType = 'goods';
  String _stockMgmt = 'normal';
  String _costingMethod = 'weighted_average';
  bool _trackInventory = true;
  bool _trackExpiry = false;
  bool _allowNegative = false;
  String _baseUnitId = '';
  String _baseUnitLabel = '';
  bool _baseUnitAllowDecimal = true;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _nameCtrl.text = e['name']?.toString() ?? '';
      _codeCtrl.text = e['code']?.toString() ?? '';
      _barcodeCtrl.text = e['barcode']?.toString() ?? '';
      _hsnCtrl.text = e['hsn_sac_code']?.toString() ?? '';
      _saleRateCtrl.text = (e['standard_sale_rate'] ?? 0).toString();
      _purchaseRateCtrl.text = (e['standard_purchase_rate'] ?? 0).toString();
      _gstCtrl.text = (e['gst_rate'] ?? 18).toString();
      _cessCtrl.text = (e['cess_rate'] ?? 0).toString();
      _minStockCtrl.text = (e['min_stock_level'] ?? 0).toString();
      _reorderCtrl.text = (e['reorder_level'] ?? 0).toString();
      _maxStockCtrl.text = (e['max_stock_level'] ?? 0).toString();
      _itemType = e['item_type']?.toString() ?? 'goods';
      _stockMgmt = e['stock_management_type']?.toString() ?? 'normal';
      _costingMethod = e['costing_method']?.toString() ?? 'weighted_average';
      _trackInventory = e['track_inventory'] != false;
      _trackExpiry = e['track_expiry'] == true;
      _allowNegative = e['allow_negative_stock'] == true;
      _baseUnitId = e['base_unit_id']?.toString() ?? '';
      _baseUnitLabel = e['base_unit']?['symbol']?.toString() ?? '';
      if (e['base_unit'] is Map) {
        _baseUnitAllowDecimal = e['base_unit']['allow_decimal'] == true;
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _barcodeCtrl.dispose();
    _hsnCtrl.dispose();
    _saleRateCtrl.dispose();
    _purchaseRateCtrl.dispose();
    _gstCtrl.dispose();
    _cessCtrl.dispose();
    _minStockCtrl.dispose();
    _reorderCtrl.dispose();
    _maxStockCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final gst = double.tryParse(_gstCtrl.text) ?? 0;
    final cess = double.tryParse(_cessCtrl.text) ?? 0;
    final ruleErr = ErpValidators.validateItemConfig(
      itemType: _itemType,
      trackInventory: _trackInventory,
      gstRate: gst,
      cessRate: cess,
    );
    if (ruleErr != null) {
      showErpSnack(context, ruleErr, isError: true);
      return;
    }
    final minQty = double.tryParse(_minStockCtrl.text) ?? 0;
    final reorderQty = double.tryParse(_reorderCtrl.text) ?? 0;
    final maxQty = double.tryParse(_maxStockCtrl.text) ?? 0;
    if (!_baseUnitAllowDecimal &&
        (!ErpValidators.isWholeNumber(minQty) ||
            !ErpValidators.isWholeNumber(reorderQty) ||
            !ErpValidators.isWholeNumber(maxQty))) {
      showErpSnack(
        context,
        'Min, Reorder/Alert & Max stock quantities must be whole numbers for the selected base unit.',
        isError: true,
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final payload = {
        'name': _nameCtrl.text.trim(),
        'code': _codeCtrl.text.trim().isEmpty ? null : _codeCtrl.text.trim(),
        'barcode':
            _barcodeCtrl.text.trim().isEmpty ? null : _barcodeCtrl.text.trim(),
        'hsn_sac_code':
            _hsnCtrl.text.trim().isEmpty ? null : _hsnCtrl.text.trim(),
        'item_type': _itemType,
        'base_unit_id': _baseUnitId,
        'standard_sale_rate': double.tryParse(_saleRateCtrl.text) ?? 0,
        'standard_purchase_rate': double.tryParse(_purchaseRateCtrl.text) ?? 0,
        'gst_rate': gst,
        'cess_rate': cess,
        'min_stock_level': minQty,
        'reorder_level': reorderQty,
        'max_stock_level': maxQty,
        'track_inventory': _itemType == 'goods' ? _trackInventory : false,
        'stock_management_type': _itemType == 'goods' ? _stockMgmt : 'normal',
        'track_batch': _stockMgmt == 'batch' || _stockMgmt == 'lot',
        'track_serial': _stockMgmt == 'serial',
        'track_expiry': _trackExpiry,
        'allow_negative_stock': _allowNegative,
        'costing_method': _costingMethod,
      };
      if (_isEdit) {
        await ErpServices.put('/items/${widget.existing!['id']}', payload);
      } else {
        await ErpServices.post('/items', payload);
      }
      if (mounted) {
        showErpSnack(context, _isEdit ? 'Item updated.' : 'Item created.');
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
      appBar: AppBar(title: Text(_isEdit ? 'Edit Item' : 'New Item')),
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
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(labelText: 'Item Name *'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Item name is required.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _itemType,
                            decoration:
                                const InputDecoration(labelText: 'Type'),
                            items: const [
                              DropdownMenuItem(
                                  value: 'goods', child: Text('Goods')),
                              DropdownMenuItem(
                                  value: 'service', child: Text('Service')),
                            ],
                            onChanged: (v) => setState(() {
                              _itemType = v ?? 'goods';
                              if (_itemType == 'service') _trackInventory = false;
                            }),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: AsyncPickerField(
                            label: 'Base Unit *',
                            valueId: _baseUnitId,
                            valueLabel: _baseUnitLabel,
                            fetchOptions: MasterPickers.units,
                            onSelected: (opt) => setState(() {
                              _baseUnitId = opt.id;
                              _baseUnitLabel = opt.label;
                              _baseUnitAllowDecimal =
                                  opt.raw['allow_decimal'] == true;
                            }),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _codeCtrl,
                            decoration: const InputDecoration(labelText: 'SKU Code'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _barcodeCtrl,
                            decoration: const InputDecoration(labelText: 'Barcode'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _hsnCtrl,
                            decoration:
                                const InputDecoration(labelText: 'HSN / SAC'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _gstCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(labelText: 'GST %'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _cessCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(labelText: 'Cess %'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _saleRateCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration:
                                const InputDecoration(labelText: 'Sale Rate (₹)'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _purchaseRateCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                                labelText: 'Purchase Rate (₹)'),
                          ),
                        ),
                      ],
                    ),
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
                      title: const Text('Track Inventory'),
                      value: _trackInventory,
                      onChanged: _itemType == 'service'
                          ? null
                          : (v) => setState(() => _trackInventory = v),
                    ),
                    if (_trackInventory && _itemType == 'goods') ...[
                      DropdownButtonFormField<String>(
                        value: _stockMgmt,
                        decoration:
                            const InputDecoration(labelText: 'Stock Tracking Mode'),
                        items: const [
                          DropdownMenuItem(value: 'normal', child: Text('Normal')),
                          DropdownMenuItem(value: 'batch', child: Text('Batch')),
                          DropdownMenuItem(value: 'lot', child: Text('Lot')),
                          DropdownMenuItem(value: 'serial', child: Text('Serial / IMEI')),
                        ],
                        onChanged: (v) =>
                            setState(() => _stockMgmt = v ?? 'normal'),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        value: _costingMethod,
                        decoration:
                            const InputDecoration(labelText: 'Costing Method'),
                        items: const [
                          DropdownMenuItem(
                              value: 'weighted_average',
                              child: Text('Weighted Average')),
                          DropdownMenuItem(value: 'fifo', child: Text('FIFO')),
                          DropdownMenuItem(
                              value: 'standard', child: Text('Standard')),
                        ],
                        onChanged: (v) => setState(
                            () => _costingMethod = v ?? 'weighted_average'),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              key: ValueKey('min-$_baseUnitId-$_baseUnitAllowDecimal'),
                              controller: _minStockCtrl,
                              keyboardType: TextInputType.numberWithOptions(
                                decimal: _baseUnitAllowDecimal,
                              ),
                              inputFormatters: [
                                _baseUnitAllowDecimal
                                    ? FilteringTextInputFormatter.allow(
                                        RegExp(r'^\d*\.?\d{0,3}'),
                                      )
                                    : FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Min Qty',
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              key: ValueKey('reorder-$_baseUnitId-$_baseUnitAllowDecimal'),
                              controller: _reorderCtrl,
                              keyboardType: TextInputType.numberWithOptions(
                                decimal: _baseUnitAllowDecimal,
                              ),
                              inputFormatters: [
                                _baseUnitAllowDecimal
                                    ? FilteringTextInputFormatter.allow(
                                        RegExp(r'^\d*\.?\d{0,3}'),
                                      )
                                    : FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Alert Qty',
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              key: ValueKey('max-$_baseUnitId-$_baseUnitAllowDecimal'),
                              controller: _maxStockCtrl,
                              keyboardType: TextInputType.numberWithOptions(
                                decimal: _baseUnitAllowDecimal,
                              ),
                              inputFormatters: [
                                _baseUnitAllowDecimal
                                    ? FilteringTextInputFormatter.allow(
                                        RegExp(r'^\d*\.?\d{0,3}'),
                                      )
                                    : FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Max Qty',
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Track Expiry Dates'),
                        value: _trackExpiry,
                        onChanged: (v) => setState(() => _trackExpiry = v),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Allow Negative Stock'),
                        value: _allowNegative,
                        onChanged: (v) => setState(() => _allowNegative = v),
                      ),
                    ],
                  ],
                ),
              ),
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
                : (_isEdit ? 'Update Item' : 'Save Item')),
          ),
        ),
      ),
    );
  }
}
