import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/indian_states.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/validators/erp_validators.dart';
import '../../providers/auth_provider.dart';
import '../../services/erp_services.dart';
import '../../widgets/ui_kit.dart';

class OnboardingCompanyScreen extends ConsumerStatefulWidget {
  const OnboardingCompanyScreen({super.key});

  @override
  ConsumerState<OnboardingCompanyScreen> createState() =>
      _OnboardingCompanyScreenState();
}

class _OnboardingCompanyScreenState
    extends ConsumerState<OnboardingCompanyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _legalCtrl = TextEditingController();
  final _gstinCtrl = TextEditingController();
  final _panCtrl = TextEditingController();
  final _addrCtrl = TextEditingController();
  String _stateCode = '24';
  late String _fyStart;
  late String _fyEnd;
  bool _saving = false;
  bool _lookingUp = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final fyYear = now.month >= 4 ? now.year : now.year - 1;
    _fyStart = '$fyYear-04-01';
    _fyEnd = '${fyYear + 1}-03-31';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _legalCtrl.dispose();
    _gstinCtrl.dispose();
    _panCtrl.dispose();
    _addrCtrl.dispose();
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
            _nameCtrl.text.isEmpty) {
          _nameCtrl.text = (res['trade_name'] ?? res['legal_name']).toString();
        }
        if (res['legal_name'] != null) {
          _legalCtrl.text = res['legal_name'].toString();
        }
        if (res['address'] != null && _addrCtrl.text.isEmpty) {
          _addrCtrl.text = res['address'].toString();
        }
        if (parsed.stateCode != null) _stateCode = parsed.stateCode!;
        if (parsed.pan != null) _panCtrl.text = parsed.pan!;
      });
      showErpSnack(context, 'Company details auto-filled from GSTIN.');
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
      await ErpServices.post('/setup/company', {
        'name': _nameCtrl.text.trim(),
        'legal_name': _legalCtrl.text.trim().isEmpty ? null : _legalCtrl.text.trim(),
        'gstin': _gstinCtrl.text.trim().isEmpty
            ? null
            : _gstinCtrl.text.trim().toUpperCase(),
        'pan': _panCtrl.text.trim().isEmpty ? null : _panCtrl.text.trim().toUpperCase(),
        'state_code': _stateCode,
        'address': _addrCtrl.text.trim().isEmpty ? null : _addrCtrl.text.trim(),
        'fy_start_date': _fyStart,
        'fy_end_date': _fyEnd,
      });
      await ref.read(authProvider.notifier).refreshCompaniesAndFy();
      if (mounted) showErpSnack(context, 'Company created and initialized!');
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Setup Your Company'),
        actions: [
          TextButton(
            onPressed: () => ref.read(authProvider.notifier).logout(),
            child: const Text('Logout'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Company & Financial Year Setup',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'We will bootstrap your Chart of Accounts, Tax Rates, Godown, Units & Voucher Series automatically.',
                      style: TextStyle(fontSize: 12.5, color: AppColors.ink500),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _gstinCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              labelText: 'GSTIN (optional)',
                            ),
                            onChanged: (v) {
                              final parsed = ErpValidators.parseGstin(v);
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
                          child: Text(_lookingUp ? '…' : 'Auto-fill'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(labelText: 'Company Name *'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Company name is required.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _legalCtrl,
                      decoration: const InputDecoration(labelText: 'Legal Name'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: _stateCode,
                      decoration: const InputDecoration(labelText: 'State *'),
                      items: kIndianStates
                          .map((s) => DropdownMenuItem(
                                value: s.code,
                                child: Text(
                                  s.label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _stateCode = v ?? '24'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _panCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(labelText: 'PAN'),
                      validator: (v) =>
                          ErpValidators.isValidPan(v) ? null : 'Invalid 10-character PAN.',
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _addrCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Address'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DatePickerField(
                            label: 'FY Start Date *',
                            value: _fyStart,
                            onChanged: (d) => setState(() => _fyStart = d),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DatePickerField(
                            label: 'FY End Date *',
                            value: _fyEnd,
                            onChanged: (d) => setState(() => _fyEnd = d),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _saving ? null : _submit,
                      child: Text(_saving ? 'Initializing…' : 'Create Company'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
