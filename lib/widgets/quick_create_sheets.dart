import 'package:flutter/material.dart';
import '../core/constants/indian_states.dart';
import '../core/network/api_client.dart';
import '../core/theme/app_theme.dart';
import '../core/validators/erp_validators.dart';
import '../services/erp_services.dart';
import '../services/master_pickers.dart';
import 'async_picker_field.dart';
import 'ui_kit.dart';

class QuickCreateSheets {
  QuickCreateSheets._();

  static Future<PickerOption?> party(
    BuildContext context, {
    String defaultType = 'customer',
  }) {
    return showModalBottomSheet<PickerOption>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _QuickPartySheet(defaultType: defaultType),
    );
  }

  static Future<PickerOption?> item(BuildContext context) {
    return showModalBottomSheet<PickerOption>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _QuickItemSheet(),
    );
  }

  static Future<PickerOption?> godown(BuildContext context) {
    return showModalBottomSheet<PickerOption>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _QuickGodownSheet(),
    );
  }

  static Future<PickerOption?> unit(BuildContext context) {
    return showModalBottomSheet<PickerOption>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _QuickUnitSheet(),
    );
  }
}

class _QuickPartySheet extends StatefulWidget {
  final String defaultType;
  const _QuickPartySheet({required this.defaultType});

  @override
  State<_QuickPartySheet> createState() => _QuickPartySheetState();
}

class _QuickPartySheetState extends State<_QuickPartySheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _gstinCtrl = TextEditingController();
  final _panCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  late String _partyType = widget.defaultType;
  String _stateCode = '24';
  bool _saving = false;
  bool _lookingUp = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _gstinCtrl.dispose();
    _panCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookupGstin() async {
    final parsed = ErpValidators.parseGstin(_gstinCtrl.text);
    if (!parsed.validChecksum) {
      showErpSnack(context, 'Enter a valid 15-character GSTIN first.', isError: true);
      return;
    }
    setState(() => _lookingUp = true);
    try {
      final res = await ErpServices.gstinLookup(parsed.gstin);
      if (!mounted) return;
      setState(() {
        if ((res['trade_name'] ?? res['legal_name']) != null &&
            _nameCtrl.text.trim().isEmpty) {
          _nameCtrl.text = (res['trade_name'] ?? res['legal_name']).toString();
        }
        if (parsed.stateCode != null) _stateCode = parsed.stateCode!;
        if (parsed.pan != null) _panCtrl.text = parsed.pan!;
      });
      showErpSnack(context, 'GSTIN details auto-filled.');
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _lookingUp = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final created = await ErpServices.post('/parties', {
        'name': _nameCtrl.text.trim(),
        'party_type': _partyType,
        'gstin': _gstinCtrl.text.trim().isEmpty ? null : _gstinCtrl.text.trim().toUpperCase(),
        'pan': _panCtrl.text.trim().isEmpty ? null : _panCtrl.text.trim().toUpperCase(),
        'state_code': _stateCode,
        'phone': _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
        'email': _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
        'gst_registration_type':
            _gstinCtrl.text.trim().isNotEmpty ? 'regular' : 'unregistered',
      });
      if (!mounted) return;
      Navigator.pop(
        context,
        PickerOption(
          id: created['id'].toString(),
          label: created['name']?.toString() ?? _nameCtrl.text.trim(),
          sublabel: created['party_type']?.toString(),
          raw: created,
        ),
      );
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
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
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Quick Create Party',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _partyType,
                decoration: const InputDecoration(labelText: 'Party Type'),
                items: const [
                  DropdownMenuItem(value: 'customer', child: Text('Customer')),
                  DropdownMenuItem(value: 'vendor', child: Text('Vendor')),
                  DropdownMenuItem(value: 'both', child: Text('Both')),
                ],
                onChanged: (v) => setState(() => _partyType = v ?? 'customer'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Party Name *'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Party name is required.' : null,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _gstinCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(labelText: 'GSTIN (optional)'),
                      onChanged: (val) {
                        final parsed = ErpValidators.parseGstin(val);
                        if (parsed.stateCode != null) {
                          setState(() => _stateCode = parsed.stateCode!);
                        }
                        if (parsed.pan != null && _panCtrl.text.isEmpty) {
                          _panCtrl.text = parsed.pan!;
                        }
                      },
                      validator: ErpValidators.validateGstinValue,
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: _lookingUp ? null : _lookupGstin,
                    child: _lookingUp
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Lookup'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _stateCode,
                decoration: const InputDecoration(labelText: 'State *'),
                items: kIndianStates
                    .map((s) => DropdownMenuItem(value: s.code, child: Text(s.label)))
                    .toList(),
                onChanged: (v) => setState(() => _stateCode = v ?? '24'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Phone'),
                      validator: (v) =>
                          ErpValidators.isValidPhone(v) ? null : 'Invalid phone number.',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email'),
                      validator: (v) =>
                          ErpValidators.isValidEmail(v) ? null : 'Invalid email.',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _saving ? null : _submit,
                child: Text(_saving ? 'Saving…' : 'Create Party'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickItemSheet extends StatefulWidget {
  const _QuickItemSheet();

  @override
  State<_QuickItemSheet> createState() => _QuickItemSheetState();
}

class _QuickItemSheetState extends State<_QuickItemSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _hsnCtrl = TextEditingController();
  final _saleRateCtrl = TextEditingController(text: '0');
  final _purchaseRateCtrl = TextEditingController(text: '0');
  final _gstCtrl = TextEditingController(text: '18');
  String _itemType = 'goods';
  String _stockMgmt = 'normal';
  bool _trackInventory = true;
  String? _unitId;
  String? _unitLabel;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _hsnCtrl.dispose();
    _saleRateCtrl.dispose();
    _purchaseRateCtrl.dispose();
    _gstCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final gst = double.tryParse(_gstCtrl.text) ?? 0;
    final ruleErr = ErpValidators.validateItemConfig(
      itemType: _itemType,
      trackInventory: _trackInventory,
      gstRate: gst,
    );
    if (ruleErr != null) {
      showErpSnack(context, ruleErr, isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final created = await ErpServices.post('/items', {
        'name': _nameCtrl.text.trim(),
        'item_type': _itemType,
        'base_unit_id': _unitId,
        'hsn_sac_code': _hsnCtrl.text.trim().isEmpty ? null : _hsnCtrl.text.trim(),
        'standard_sale_rate': double.tryParse(_saleRateCtrl.text) ?? 0,
        'standard_purchase_rate': double.tryParse(_purchaseRateCtrl.text) ?? 0,
        'gst_rate': gst,
        'track_inventory': _itemType == 'goods' ? _trackInventory : false,
        'stock_management_type': _itemType == 'goods' ? _stockMgmt : 'normal',
        'track_batch': _stockMgmt == 'batch' || _stockMgmt == 'lot',
        'track_serial': _stockMgmt == 'serial',
      });
      if (!mounted) return;
      Navigator.pop(
        context,
        PickerOption(
          id: created['id'].toString(),
          label: created['name']?.toString() ?? _nameCtrl.text.trim(),
          raw: created,
        ),
      );
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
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
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Quick Create Item',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Item Name *'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Item name is required.' : null,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _itemType,
                      decoration: const InputDecoration(labelText: 'Item Type'),
                      items: const [
                        DropdownMenuItem(value: 'goods', child: Text('Goods')),
                        DropdownMenuItem(value: 'service', child: Text('Service')),
                      ],
                      onChanged: (v) => setState(() {
                        _itemType = v ?? 'goods';
                        if (_itemType == 'service') _trackInventory = false;
                      }),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _stockMgmt,
                      decoration: const InputDecoration(labelText: 'Tracking'),
                      items: const [
                        DropdownMenuItem(value: 'normal', child: Text('Normal')),
                        DropdownMenuItem(value: 'batch', child: Text('Batch')),
                        DropdownMenuItem(value: 'lot', child: Text('Lot')),
                        DropdownMenuItem(value: 'serial', child: Text('Serial')),
                      ],
                      onChanged: _itemType == 'service'
                          ? null
                          : (v) => setState(() => _stockMgmt = v ?? 'normal'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              AsyncPickerField(
                label: 'Base Unit *',
                valueId: _unitId,
                valueLabel: _unitLabel,
                fetchOptions: MasterPickers.units,
                onSelected: (opt) => setState(() {
                  _unitId = opt.id;
                  _unitLabel = opt.label;
                }),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _saleRateCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Sale Rate'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _purchaseRateCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Purchase Rate'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _gstCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'GST %'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _hsnCtrl,
                decoration: const InputDecoration(labelText: 'HSN / SAC Code'),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: _saving ? null : _submit,
                child: Text(_saving ? 'Saving…' : 'Create Item'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickGodownSheet extends StatefulWidget {
  const _QuickGodownSheet();

  @override
  State<_QuickGodownSheet> createState() => _QuickGodownSheetState();
}

class _QuickGodownSheetState extends State<_QuickGodownSheet> {
  final _nameCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Quick Create Godown',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Godown Name *'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _codeCtrl,
            decoration: const InputDecoration(labelText: 'Code (optional)'),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: _saving
                ? null
                : () async {
                    if (_nameCtrl.text.trim().isEmpty) {
                      showErpSnack(context, 'Godown name is required.', isError: true);
                      return;
                    }
                    setState(() => _saving = true);
                    try {
                      final created = await ErpServices.post('/godowns', {
                        'name': _nameCtrl.text.trim(),
                        if (_codeCtrl.text.trim().isNotEmpty)
                          'code': _codeCtrl.text.trim(),
                      });
                      if (!context.mounted) return;
                      Navigator.pop(
                        context,
                        PickerOption(
                          id: created['id'].toString(),
                          label: created['name']?.toString() ?? _nameCtrl.text.trim(),
                          raw: created,
                        ),
                      );
                    } catch (e) {
                      if (context.mounted) {
                        showErpSnack(context, apiErrorMessage(e), isError: true);
                      }
                    } finally {
                      if (mounted) setState(() => _saving = false);
                    }
                  },
            child: Text(_saving ? 'Saving…' : 'Create Godown'),
          ),
        ],
      ),
    );
  }
}

class _QuickUnitSheet extends StatefulWidget {
  const _QuickUnitSheet();

  @override
  State<_QuickUnitSheet> createState() => _QuickUnitSheetState();
}

class _QuickUnitSheetState extends State<_QuickUnitSheet> {
  final _nameCtrl = TextEditingController();
  final _symbolCtrl = TextEditingController();
  bool _allowDecimal = false;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Quick Create Unit',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Unit Name (e.g. Pieces) *'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _symbolCtrl,
            decoration: const InputDecoration(labelText: 'Symbol (e.g. PCS) *'),
          ),
          const SizedBox(height: 6),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Allow Decimal Quantities'),
            subtitle: const Text(
              'Enable for KG, LTR, MTR. Disable for PCS, BOX.',
              style: TextStyle(fontSize: 12),
            ),
            value: _allowDecimal,
            onChanged: (v) => setState(() => _allowDecimal = v),
          ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: _saving
                ? null
                : () async {
                    if (_nameCtrl.text.trim().isEmpty ||
                        _symbolCtrl.text.trim().isEmpty) {
                      showErpSnack(context, 'Name and symbol are required.', isError: true);
                      return;
                    }
                    setState(() => _saving = true);
                    try {
                      final created = await ErpServices.post('/units-of-measure', {
                        'name': _nameCtrl.text.trim(),
                        'symbol': _symbolCtrl.text.trim().toUpperCase(),
                        'allow_decimal': _allowDecimal,
                      });
                      if (!context.mounted) return;
                      Navigator.pop(
                        context,
                        PickerOption(
                          id: created['id'].toString(),
                          label: created['symbol']?.toString() ??
                              _symbolCtrl.text.trim().toUpperCase(),
                          raw: created,
                        ),
                      );
                    } catch (e) {
                      if (context.mounted) {
                        showErpSnack(context, apiErrorMessage(e), isError: true);
                      }
                    } finally {
                      if (mounted) setState(() => _saving = false);
                    }
                  },
            child: Text(_saving ? 'Saving…' : 'Create Unit'),
          ),
        ],
      ),
    );
  }
}
