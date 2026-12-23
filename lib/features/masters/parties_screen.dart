import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/indian_states.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/validators/erp_validators.dart';
import '../../providers/auth_provider.dart';
import '../../services/erp_services.dart';
import '../../widgets/ui_kit.dart';

class PartiesScreen extends ConsumerStatefulWidget {
  const PartiesScreen({super.key});

  @override
  ConsumerState<PartiesScreen> createState() => _PartiesScreenState();
}

class _PartiesScreenState extends ConsumerState<PartiesScreen> {
  List<Map<String, dynamic>> _rows = const [];
  bool _loading = true;
  String _search = '';
  String _typeFilter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final rows = await ErpServices.list('/parties', params: {
        if (_search.isNotEmpty) 'search': _search,
        if (_typeFilter != 'all') 'party_type': _typeFilter,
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
      appBar: AppBar(title: const Text('Parties (Customers & Vendors)')),
      floatingActionButton: auth.can('party.create')
          ? FloatingActionButton.extended(
              onPressed: () async {
                final ok = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const PartyFormScreen()),
                );
                if (ok == true) _load();
              },
              icon: const Icon(Icons.add),
              label: const Text('New Party'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search party name, GSTIN or phone…',
                prefixIcon: Icon(Icons.search, size: 18),
              ),
              onSubmitted: (v) {
                _search = v.trim();
                _load();
              },
              onChanged: (v) => _search = v.trim(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _PartyFilterTabs(
              selected: _typeFilter,
              onChanged: (t) {
                if (_typeFilter == t) return;
                setState(() => _typeFilter = t);
                _load();
              },
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _rows.isEmpty
                    ? const EmptyStateView(
                        icon: Icons.people_outline,
                        title: 'No parties found',
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 88),
                          itemCount: _rows.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final p = _rows[i];
                            return Card(
                              child: ListTile(
                                onTap: () async {
                                  final ok = await Navigator.push<bool>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => PartyFormScreen(existing: p),
                                    ),
                                  );
                                  if (ok == true) _load();
                                },
                                title: Text(
                                  p['name']?.toString() ?? '—',
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                subtitle: Text(
                                  [
                                    ErpFormat.titleize(p['party_type']?.toString()),
                                    if ((p['gstin']?.toString() ?? '').isNotEmpty)
                                      'GSTIN: ${p['gstin']}',
                                    if ((p['phone']?.toString() ?? '').isNotEmpty)
                                      p['phone'].toString(),
                                  ].join(' • '),
                                  style: const TextStyle(fontSize: 12),
                                ),
                                trailing: const Icon(Icons.chevron_right),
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

class _PartyFilterTabs extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;

  const _PartyFilterTabs({
    required this.selected,
    required this.onChanged,
  });

  static const _tabs = [
    (id: 'all', label: 'All', icon: Icons.groups_outlined),
    (id: 'customer', label: 'Customer', icon: Icons.person_outline_rounded),
    (id: 'vendor', label: 'Vendor', icon: Icons.storefront_outlined),
    (id: 'both', label: 'Both', icon: Icons.sync_alt_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest
            .withValues(alpha: isDark ? 0.55 : 0.7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.45 : 0.65),
          width: 1,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final useExpanded = constraints.maxWidth >= 340 && textScale <= 1.15;

          Widget buildTab(({String id, String label, IconData icon}) tab) {
            final isSelected = selected == tab.id;
            final fg = isSelected ? scheme.primary : scheme.onSurfaceVariant;

            final pill = Semantics(
              button: true,
              selected: isSelected,
              label: '${tab.label} parties filter',
              child: ExcludeSemantics(
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => onChanged(tab.id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      constraints: const BoxConstraints(minHeight: 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected ? scheme.surface : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: isSelected
                            ? Border.all(
                                color: scheme.primary.withValues(
                                  alpha: isDark ? 0.35 : 0.18,
                                ),
                                width: 1,
                              )
                            : null,
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: scheme.shadow.withValues(
                                    alpha: isDark ? 0.28 : 0.08,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(tab.icon, size: 15, color: fg),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              tab.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontSize: 12.5,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: fg,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );

            return useExpanded ? Expanded(child: pill) : pill;
          }

          if (useExpanded) {
            return Row(children: _tabs.map(buildTab).toList());
          }
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: _tabs.map(buildTab).toList()),
          );
        },
      ),
    );
  }
}

class PartyFormScreen extends StatefulWidget {
  final Map<String, dynamic>? existing;
  const PartyFormScreen({super.key, this.existing});

  @override
  State<PartyFormScreen> createState() => _PartyFormScreenState();
}

class _PartyFormScreenState extends State<PartyFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _gstinCtrl = TextEditingController();
  final _panCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addrCtrl = TextEditingController();
  final _bankAccNameCtrl = TextEditingController();
  final _bankNameCtrl = TextEditingController();
  final _bankAccNoCtrl = TextEditingController();
  final _bankIfscCtrl = TextEditingController();
  final _creditLimitCtrl = TextEditingController();
  final _creditCountCtrl = TextEditingController();
  final _openBalCtrl = TextEditingController(text: '0');

  String _partyType = 'customer';
  String _gstRegType = 'regular';
  String _stateCode = '24';
  String _creditAction = 'warn_allow';
  String _openBalType = 'debit';
  bool _saving = false;
  bool _lookingUp = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _nameCtrl.text = e['name']?.toString() ?? '';
      _gstinCtrl.text = e['gstin']?.toString() ?? '';
      _panCtrl.text = e['pan']?.toString() ?? '';
      _emailCtrl.text = e['email']?.toString() ?? '';
      _phoneCtrl.text = e['phone']?.toString() ?? '';
      _addrCtrl.text = e['billing_address']?.toString() ?? e['address']?.toString() ?? '';
      _bankAccNameCtrl.text = e['bank_account_name']?.toString() ?? '';
      _bankNameCtrl.text = e['bank_name']?.toString() ?? '';
      _bankAccNoCtrl.text = e['bank_account_number']?.toString() ?? '';
      _bankIfscCtrl.text = e['bank_ifsc_code']?.toString() ?? '';
      _creditLimitCtrl.text = e['credit_limit']?.toString() ?? '';
      _creditCountCtrl.text = e['credit_invoice_count_limit']?.toString() ?? '';
      _openBalCtrl.text = (e['opening_balance'] ?? 0).toString();
      _partyType = e['party_type']?.toString() ?? 'customer';
      _gstRegType = e['gst_registration_type']?.toString() ?? 'regular';
      _stateCode = e['state_code']?.toString() ?? '24';
      _creditAction = e['credit_limit_action']?.toString() ?? 'warn_allow';
      _openBalType = e['opening_balance_type']?.toString() ?? 'debit';
    }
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
        if (res['address'] != null && _addrCtrl.text.trim().isEmpty) {
          _addrCtrl.text = res['address'].toString();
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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final bankErr = ErpValidators.validateBankDetails(
      accountName: _bankAccNameCtrl.text,
      bankName: _bankNameCtrl.text,
      accountNumber: _bankAccNoCtrl.text,
      ifscCode: _bankIfscCtrl.text,
    );
    if (bankErr != null) {
      showErpSnack(context, bankErr, isError: true);
      return;
    }

    setState(() => _saving = true);
    try {
      final payload = {
        'name': _nameCtrl.text.trim(),
        'party_type': _partyType,
        'gst_registration_type': _gstRegType,
        'gstin': _gstinCtrl.text.trim().isEmpty
            ? null
            : _gstinCtrl.text.trim().toUpperCase(),
        'pan': _panCtrl.text.trim().isEmpty
            ? null
            : _panCtrl.text.trim().toUpperCase(),
        'state_code': _stateCode,
        'email': _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
        'billing_address':
            _addrCtrl.text.trim().isEmpty ? null : _addrCtrl.text.trim(),
        'bank_account_name': _bankAccNameCtrl.text.trim().isEmpty
            ? null
            : _bankAccNameCtrl.text.trim(),
        'bank_name':
            _bankNameCtrl.text.trim().isEmpty ? null : _bankNameCtrl.text.trim(),
        'bank_account_number': _bankAccNoCtrl.text.trim().isEmpty
            ? null
            : _bankAccNoCtrl.text.trim(),
        'bank_ifsc_code': _bankIfscCtrl.text.trim().isEmpty
            ? null
            : _bankIfscCtrl.text.trim().toUpperCase(),
        if (_creditLimitCtrl.text.trim().isNotEmpty)
          'credit_limit': double.tryParse(_creditLimitCtrl.text.trim()),
        if (_creditCountCtrl.text.trim().isNotEmpty)
          'credit_invoice_count_limit':
              int.tryParse(_creditCountCtrl.text.trim()),
        'credit_limit_action': _creditAction,
        'opening_balance': double.tryParse(_openBalCtrl.text.trim()) ?? 0,
        'opening_balance_type': _openBalType,
      };
      if (_isEdit) {
        await ErpServices.put('/parties/${widget.existing!['id']}', payload);
      } else {
        await ErpServices.post('/parties', payload);
      }
      if (mounted) {
        showErpSnack(context, _isEdit ? 'Party updated.' : 'Party created.');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _gstinCtrl.dispose();
    _panCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addrCtrl.dispose();
    _bankAccNameCtrl.dispose();
    _bankNameCtrl.dispose();
    _bankAccNoCtrl.dispose();
    _bankIfscCtrl.dispose();
    _creditLimitCtrl.dispose();
    _creditCountCtrl.dispose();
    _openBalCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Party' : 'New Party')),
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
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: const {'customer', 'vendor', 'both'}
                                    .contains(_partyType)
                                ? _partyType
                                : 'customer',
                            decoration:
                                const InputDecoration(labelText: 'Party Type'),
                            items: const [
                              DropdownMenuItem(
                                  value: 'customer',
                                  child: Text('Customer',
                                      overflow: TextOverflow.ellipsis)),
                              DropdownMenuItem(
                                  value: 'vendor',
                                  child: Text('Vendor',
                                      overflow: TextOverflow.ellipsis)),
                              DropdownMenuItem(
                                  value: 'both',
                                  child: Text('Both',
                                      overflow: TextOverflow.ellipsis)),
                            ],
                            onChanged: (v) =>
                                setState(() => _partyType = v ?? 'customer'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: const {
                              'regular',
                              'composition',
                              'unregistered',
                              'consumer',
                              'sez',
                              'overseas',
                            }.contains(_gstRegType)
                                ? _gstRegType
                                : 'regular',
                            decoration:
                                const InputDecoration(labelText: 'GST Reg'),
                            items: const [
                              DropdownMenuItem(
                                  value: 'regular',
                                  child: Text('Regular',
                                      overflow: TextOverflow.ellipsis)),
                              DropdownMenuItem(
                                  value: 'composition',
                                  child: Text('Composition',
                                      overflow: TextOverflow.ellipsis)),
                              DropdownMenuItem(
                                  value: 'unregistered',
                                  child: Text('Unregistered',
                                      overflow: TextOverflow.ellipsis)),
                              DropdownMenuItem(
                                  value: 'consumer',
                                  child: Text('Consumer',
                                      overflow: TextOverflow.ellipsis)),
                              DropdownMenuItem(
                                  value: 'sez',
                                  child: Text('SEZ',
                                      overflow: TextOverflow.ellipsis)),
                              DropdownMenuItem(
                                  value: 'overseas',
                                  child: Text('Overseas',
                                      overflow: TextOverflow.ellipsis)),
                            ],
                            onChanged: (v) =>
                                setState(() => _gstRegType = v ?? 'regular'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(labelText: 'Party Name *'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Party name is required.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _gstinCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(labelText: 'GSTIN'),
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
                          child: Text(_lookingUp ? '…' : 'Lookup'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _panCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(labelText: 'PAN'),
                            validator: (v) => ErpValidators.isValidPan(v)
                                ? null
                                : 'Invalid 10-char PAN.',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: kIndianStateCodes.contains(_stateCode)
                                ? _stateCode
                                : null,
                            decoration:
                                const InputDecoration(labelText: 'State *'),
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
                                setState(() => _stateCode = v ?? '24'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(labelText: 'Phone'),
                            validator: (v) => ErpValidators.isValidPhone(v)
                                ? null
                                : 'Invalid phone.',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(labelText: 'Email'),
                            validator: (v) => ErpValidators.isValidEmail(v)
                                ? null
                                : 'Invalid email.',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _addrCtrl,
                      maxLines: 2,
                      decoration:
                          const InputDecoration(labelText: 'Billing Address'),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('CREDIT & OPENING BALANCE',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink500)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _creditLimitCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                                labelText: 'Credit Limit (₹)'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _creditCountCtrl,
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'Max Open Bills'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: const {'warn_allow', 'warn_restrict'}
                              .contains(_creditAction)
                          ? _creditAction
                          : 'warn_allow',
                      decoration: const InputDecoration(
                          labelText: 'When Credit Limit Exceeded'),
                      items: const [
                        DropdownMenuItem(
                            value: 'warn_allow',
                            child: Text('Warn & Allow',
                                overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(
                            value: 'warn_restrict',
                            child: Text('Block Creation',
                                overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) =>
                          setState(() => _creditAction = v ?? 'warn_allow'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            controller: _openBalCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                                labelText: 'Opening Balance'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: const {'debit', 'credit'}
                                    .contains(_openBalType)
                                ? _openBalType
                                : 'debit',
                            decoration: const InputDecoration(labelText: 'Dr/Cr'),
                            items: const [
                              DropdownMenuItem(
                                  value: 'debit',
                                  child: Text('Dr',
                                      overflow: TextOverflow.ellipsis)),
                              DropdownMenuItem(
                                  value: 'credit',
                                  child: Text('Cr',
                                      overflow: TextOverflow.ellipsis)),
                            ],
                            onChanged: (v) =>
                                setState(() => _openBalType = v ?? 'debit'),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('BANK DETAILS (OPTIONAL)',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink500)),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _bankAccNameCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Account Holder Name'),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _bankNameCtrl,
                      decoration: const InputDecoration(labelText: 'Bank Name'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _bankAccNoCtrl,
                            decoration:
                                const InputDecoration(labelText: 'Account Number'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _bankIfscCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(labelText: 'IFSC'),
                            validator: (v) => ErpValidators.isValidIfsc(v)
                                ? null
                                : 'Invalid IFSC.',
                          ),
                        ),
                      ],
                    ),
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
                : (_isEdit ? 'Update Party' : 'Save Party')),
          ),
        ),
      ),
    );
  }
}
