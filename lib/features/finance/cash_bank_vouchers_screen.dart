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
import '../../widgets/ui_kit.dart';

class CashBankVouchersScreen extends ConsumerStatefulWidget {
  const CashBankVouchersScreen({super.key});

  @override
  ConsumerState<CashBankVouchersScreen> createState() =>
      _CashBankVouchersScreenState();
}

class _CashBankVouchersScreenState
    extends ConsumerState<CashBankVouchersScreen> {
  List<Map<String, dynamic>> _rows = const [];
  bool _loading = true;
  String _typeFilter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final rows = await ErpServices.list('/cash-bank-vouchers', params: {
        if (_typeFilter != 'all') 'voucher_type': _typeFilter,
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
      appBar: AppBar(title: const Text('Receipts, Payments & Contra')),
      floatingActionButton: auth.can('cash_bank_voucher.create')
          ? FloatingActionButton.extended(
              onPressed: () async {
                final ok = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const CashBankVoucherFormScreen()),
                );
                if (ok == true) _load();
              },
              icon: const Icon(Icons.add),
              label: const Text('New Voucher'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: _VoucherFilterTabs(
              selected: _typeFilter,
              onChanged: (t) {
                if (_typeFilter == t) return;
                setState(() => _typeFilter = t);
                _load();
              },
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _rows.isEmpty
                    ? const EmptyStateView(
                        icon: Icons.payments_outlined,
                        title: 'No vouchers yet',
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 88),
                          itemCount: _rows.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final r = _rows[i];
                            return Card(
                              child: ListTile(
                                onTap: () => _openDetail(r['id'].toString()),
                                title: Row(
                                  children: [
                                    Text(r['doc_no']?.toString() ?? '—',
                                        style: const TextStyle(
                                            fontFamily: 'monospace',
                                            fontWeight: FontWeight.w700)),
                                    const SizedBox(width: 8),
                                    StatusBadge(
                                        status:
                                            r['voucher_type']?.toString() ?? ''),
                                    const Spacer(),
                                    Text(
                                      ErpFormat.currency(
                                          ErpFormat.toDouble(r['amount'])),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800),
                                    ),
                                  ],
                                ),
                                subtitle: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${r['party']?['name'] ?? 'Contra / Self'} • ${ErpFormat.date(r['doc_date']?.toString())}',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ),
                                    StatusBadge(
                                        status:
                                            r['status']?.toString() ?? 'draft'),
                                  ],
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

  Future<void> _openDetail(String id) async {
    try {
      final doc = await ErpServices.get('/cash-bank-vouchers/$id');
      if (!mounted) return;
      await showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(doc['doc_no']?.toString() ?? '',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  StatusBadge(status: doc['status']?.toString() ?? 'draft'),
                ],
              ),
              const SizedBox(height: 8),
              Text('Type: ${ErpFormat.titleize(doc['voucher_type']?.toString())}'),
              Text('Party: ${doc['party']?['name'] ?? 'Self / Contra'}'),
              Text(
                'Amount: ${ErpFormat.currency(ErpFormat.toDouble(doc['amount']))}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        final ok = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                CashBankVoucherFormScreen(existing: doc),
                          ),
                        );
                        if (ok == true) _load();
                      },
                      child: const Text('Edit'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (doc['status'] == 'draft')
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          try {
                            await ErpServices.post('/cash-bank-vouchers/$id/post');
                            if (ctx.mounted) Navigator.pop(ctx);
                            _load();
                            if (mounted) {
                              showErpSnack(context, 'Voucher posted!');
                            }
                          } catch (e) {
                            if (mounted) {
                              showErpSnack(context, apiErrorMessage(e),
                                  isError: true);
                            }
                          }
                        },
                        child: const Text('Post'),
                      ),
                    ),
                  if (doc['status'] == 'posted')
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.rose600),
                        onPressed: () async {
                          final reason = await showReasonDialog(
                            context,
                            title: 'Reverse Voucher',
                            hint: 'Reason *',
                          );
                          if (reason == null) return;
                          try {
                            await ErpServices.post(
                                '/cash-bank-vouchers/$id/reverse',
                                {'reason': reason});
                            if (ctx.mounted) Navigator.pop(ctx);
                            _load();
                          } catch (e) {
                            if (mounted) {
                              showErpSnack(context, apiErrorMessage(e),
                                  isError: true);
                            }
                          }
                        },
                        child: const Text('Reverse'),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    }
  }
}

class _VoucherFilterTabs extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;

  const _VoucherFilterTabs({
    required this.selected,
    required this.onChanged,
  });

  static const _tabs = [
    (id: 'all', label: 'All', icon: Icons.receipt_long_outlined),
    (id: 'receipt', label: 'Receipt', icon: Icons.south_west_rounded),
    (id: 'payment', label: 'Payment', icon: Icons.north_east_rounded),
    (id: 'contra', label: 'Contra', icon: Icons.swap_horiz_rounded),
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
              label: '${tab.label} vouchers filter',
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

class CashBankVoucherFormScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic>? existing;
  const CashBankVoucherFormScreen({super.key, this.existing});

  @override
  ConsumerState<CashBankVoucherFormScreen> createState() =>
      _CashBankVoucherFormScreenState();
}

class _CashBankVoucherFormScreenState
    extends ConsumerState<CashBankVoucherFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  final _narrationCtrl = TextEditingController();
  final _taxRateCtrl = TextEditingController();
  final _taxAmtCtrl = TextEditingController();

  List<Map<String, dynamic>> _seriesList = const [];
  List<Map<String, dynamic>> _openBills = const [];
  final Map<String, double> _allocMap = {};

  String _voucherType = 'receipt';
  String _seriesId = '';
  late String _docDate;
  String _partyId = '';
  String _partyLabel = '';
  String _cashBankAccId = '';
  String _cashBankAccLabel = '';
  String _contraAccId = '';
  String _contraAccLabel = '';
  String _paymentMode = 'cash';
  String _taxType = 'none'; // none | tds | tcs
  String _taxAccId = '';
  String _taxAccLabel = '';
  bool _autoPost = true;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _docDate = e?['doc_date'] != null
        ? e!['doc_date'].toString().substring(0, 10)
        : ref.read(authProvider).defaultDocDate;
    _voucherType = e?['voucher_type']?.toString() ?? 'receipt';
    _seriesId = e?['voucher_series_id']?.toString() ?? '';
    _partyId = e?['party_id']?.toString() ?? '';
    _partyLabel = e?['party']?['name']?.toString() ?? '';
    _cashBankAccId = e?['cash_bank_account_id']?.toString() ?? '';
    _cashBankAccLabel = e?['cash_bank_account']?['name']?.toString() ?? '';
    _contraAccId = e?['contra_account_id']?.toString() ?? '';
    _contraAccLabel = e?['contra_account']?['name']?.toString() ?? '';
    _paymentMode = e?['payment_mode']?.toString() ?? 'cash';
    _amountCtrl.text = e?['amount']?.toString() ?? '';
    _refCtrl.text = e?['reference_no']?.toString() ?? '';
    _narrationCtrl.text = e?['narration']?.toString() ?? '';
    _taxType = e?['tax_deduction_type']?.toString() ?? 'none';
    _taxAccId = e?['tax_deduction_account_id']?.toString() ?? '';
    _taxAccLabel = e?['tax_deduction_account']?['name']?.toString() ?? '';
    _taxRateCtrl.text = e?['tax_deduction_rate']?.toString() ?? '';
    _taxAmtCtrl.text = e?['tax_deduction_amount']?.toString() ?? '';
    _loadSeries();
    if (_partyId.isNotEmpty && _voucherType != 'contra') _loadOpenBills();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _refCtrl.dispose();
    _narrationCtrl.dispose();
    _taxRateCtrl.dispose();
    _taxAmtCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSeries() async {
    try {
      final rows = await ErpServices.list('/voucher-series',
          params: {'voucher_type': _voucherType});
      if (!mounted) return;
      setState(() {
        _seriesList = rows;
        if (rows.isNotEmpty && !rows.any((s) => s['id'].toString() == _seriesId)) {
          _seriesId = rows.first['id'].toString();
        }
      });
    } catch (_) {}
  }

  Future<void> _loadOpenBills() async {
    if (_partyId.isEmpty || _voucherType == 'contra') {
      setState(() {
        _openBills = const [];
        _allocMap.clear();
      });
      return;
    }
    try {
      final rows = await ErpServices.list('/cash-bank-vouchers/open-bills',
          params: {'party_id': _partyId, 'voucher_type': _voucherType});
      if (mounted) setState(() => _openBills = rows);
    } catch (_) {}
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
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
    if (_voucherType == 'contra' && _cashBankAccId == _contraAccId) {
      showErpSnack(context, 'Contra account must differ from Cash/Bank account.',
          isError: true);
      return;
    }

    final amt = double.tryParse(_amountCtrl.text) ?? 0;
    final hasTax = _voucherType != 'contra' && _taxType != 'none';
    final taxAmt = hasTax ? (double.tryParse(_taxAmtCtrl.text) ?? 0) : 0.0;
    final taxRate = hasTax ? (double.tryParse(_taxRateCtrl.text) ?? 0) : 0.0;
    if (hasTax && taxAmt > 0 && _taxAccId.isEmpty) {
      showErpSnack(context, 'Select TDS / TCS ledger account.', isError: true);
      return;
    }
    final settlementTotal = hasTax ? (amt + taxAmt) : amt;
    final allocErr = ErpValidators.validateVoucherAllocations(
      voucherAmount: settlementTotal,
      allocationAmounts: _allocMap.values.toList(),
    );
    if (allocErr != null) {
      showErpSnack(context, allocErr, isError: true);
      return;
    }

    final allocations = _allocMap.entries.where((e) => e.value > 0).map((e) {
      final bill = _openBills.firstWhere(
        (b) => b['id'].toString() == e.key,
        orElse: () => const {},
      );
      return {
        'allocation_type': 'against_reference',
        'reference_source_type':
            _voucherType == 'receipt' ? 'sales_invoice' : 'purchase_bill',
        'reference_source_type_id': e.key,
        'amount': e.value,
        if (bill['doc_no'] != null) 'reference_no': bill['doc_no'],
      };
    }).toList();

    setState(() => _saving = true);
    try {
      final payload = {
        'voucher_series_id': _seriesId,
        'doc_date': _docDate,
        'voucher_type': _voucherType,
        'party_id': _voucherType == 'contra' ? null : _partyId,
        'cash_bank_account_id': _cashBankAccId,
        'contra_account_id': _voucherType == 'contra' ? _contraAccId : null,
        'payment_mode': _paymentMode,
        'reference_no':
            _refCtrl.text.trim().isEmpty ? null : _refCtrl.text.trim(),
        'amount': amt,
        'tax_deduction_type': hasTax ? _taxType : 'none',
        'tax_deduction_account_id': hasTax && taxAmt > 0 ? _taxAccId : null,
        'tax_deduction_rate': hasTax && taxRate > 0 ? taxRate : null,
        'tax_deduction_amount': hasTax && taxAmt > 0 ? taxAmt : null,
        'narration': _narrationCtrl.text.trim().isEmpty
            ? null
            : _narrationCtrl.text.trim(),
        if (allocations.isNotEmpty) 'allocations': allocations,
        'auto_post': _autoPost,
      };
      if (_isEdit) {
        await ErpServices.put(
            '/cash-bank-vouchers/${widget.existing!['id']}', payload);
      } else {
        await ErpServices.post('/cash-bank-vouchers', payload);
      }
      if (mounted) {
        showErpSnack(context, 'Voucher saved.');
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
    final totalAllocated = _allocMap.values.fold(0.0, (a, b) => a + b);
    final voucherAmt = double.tryParse(_amountCtrl.text) ?? 0;

    return Scaffold(
      appBar: AppBar(
          title: Text(_isEdit ? 'Edit Voucher' : 'New Cash/Bank Voucher')),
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
                      value: _voucherType,
                      decoration:
                          const InputDecoration(labelText: 'Voucher Type'),
                      items: const [
                        DropdownMenuItem(
                            value: 'receipt', child: Text('Receipt')),
                        DropdownMenuItem(
                            value: 'payment', child: Text('Payment')),
                        DropdownMenuItem(value: 'contra', child: Text('Contra')),
                      ],
                      onChanged: (v) {
                        setState(() {
                          _voucherType = v ?? 'receipt';
                          _allocMap.clear();
                        });
                        _loadSeries();
                        _loadOpenBills();
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _seriesList.any((s) => s['id'].toString() == _seriesId)
                          ? _seriesId
                          : null,
                      decoration:
                          const InputDecoration(labelText: 'Voucher Series *'),
                      items: _seriesList
                          .map((s) => DropdownMenuItem(
                                value: s['id'].toString(),
                                child: Text('${s['name']} (${s['prefix']})'),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _seriesId = v ?? ''),
                    ),
                    const SizedBox(height: 12),
                    DatePickerField(
                      label: 'Voucher Date *',
                      value: _docDate,
                      minDate: ErpFormat.toLocalYmd(fy?['start_date']?.toString()),
                      maxDate: ErpFormat.toLocalYmd(fy?['end_date']?.toString()),
                      onChanged: (d) => setState(() => _docDate = d),
                    ),
                    const SizedBox(height: 12),
                    if (_voucherType != 'contra') ...[
                      AsyncPickerField(
                        label: 'Party *',
                        valueId: _partyId,
                        valueLabel: _partyLabel,
                        fetchOptions: _voucherType == 'receipt'
                            ? MasterPickers.customers
                            : MasterPickers.vendors,
                        onSelected: (opt) {
                          setState(() {
                            _partyId = opt.id;
                            _partyLabel = opt.label;
                            _allocMap.clear();
                          });
                          _loadOpenBills();
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    AsyncPickerField(
                      label: 'Cash / Bank Account *',
                      valueId: _cashBankAccId,
                      valueLabel: _cashBankAccLabel,
                      fetchOptions: (q) =>
                          MasterPickers.accounts(q, cashBankOnly: true),
                      onSelected: (opt) => setState(() {
                        _cashBankAccId = opt.id;
                        _cashBankAccLabel = opt.label;
                      }),
                    ),
                    if (_voucherType == 'contra') ...[
                      const SizedBox(height: 12),
                      AsyncPickerField(
                        label: 'Contra Destination Account *',
                        valueId: _contraAccId,
                        valueLabel: _contraAccLabel,
                        fetchOptions: (q) =>
                            MasterPickers.accounts(q, cashBankOnly: true),
                        onSelected: (opt) => setState(() {
                          _contraAccId = opt.id;
                          _contraAccLabel = opt.label;
                        }),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _paymentMode,
                            decoration: const InputDecoration(labelText: 'Mode'),
                            items: const [
                              DropdownMenuItem(value: 'cash', child: Text('Cash')),
                              DropdownMenuItem(value: 'upi', child: Text('UPI')),
                              DropdownMenuItem(
                                  value: 'bank_transfer',
                                  child: Text('Bank Transfer')),
                              DropdownMenuItem(
                                  value: 'cheque', child: Text('Cheque')),
                              DropdownMenuItem(value: 'card', child: Text('Card')),
                            ],
                            onChanged: (v) =>
                                setState(() => _paymentMode = v ?? 'cash'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _amountCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration:
                                const InputDecoration(labelText: 'Amount *'),
                            onChanged: (_) => setState(() {}),
                            validator: (v) {
                              final n = double.tryParse(v ?? '');
                              if (n == null || n <= 0) return 'Amount > 0';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _refCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Reference / Cheque / UTR #'),
                    ),
                    if (_voucherType != 'contra') ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _taxType,
                        decoration: const InputDecoration(
                          labelText: 'TDS / TCS Deduction (Optional)',
                        ),
                        items: const [
                          DropdownMenuItem(value: 'none', child: Text('None')),
                          DropdownMenuItem(
                              value: 'tds', child: Text('TDS (Tax Deducted at Source)')),
                          DropdownMenuItem(
                              value: 'tcs', child: Text('TCS (Tax Collected at Source)')),
                        ],
                        onChanged: (v) => setState(() {
                          _taxType = v ?? 'none';
                          if (_taxType == 'none') {
                            _taxAccId = '';
                            _taxAccLabel = '';
                            _taxRateCtrl.clear();
                            _taxAmtCtrl.clear();
                          }
                        }),
                      ),
                      if (_taxType != 'none') ...[
                        const SizedBox(height: 10),
                        AsyncPickerField(
                          label: '${_taxType.toUpperCase()} Ledger Account *',
                          valueId: _taxAccId,
                          valueLabel: _taxAccLabel,
                          fetchOptions: (q) => MasterPickers.accounts(q),
                          onSelected: (opt) => setState(() {
                            _taxAccId = opt.id;
                            _taxAccLabel = opt.label;
                          }),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _taxRateCtrl,
                                keyboardType: const TextInputType.numberWithOptions(
                                    decimal: true),
                                decoration: InputDecoration(
                                  labelText: '${_taxType.toUpperCase()} %',
                                ),
                                onChanged: (v) {
                                  final r = double.tryParse(v) ?? 0;
                                  final net = double.tryParse(_amountCtrl.text) ?? 0;
                                  if (r > 0 && r < 100 && net > 0) {
                                    final calc = net * r / (100 - r);
                                    _taxAmtCtrl.text = calc.toStringAsFixed(2);
                                    setState(() {});
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextFormField(
                                controller: _taxAmtCtrl,
                                keyboardType: const TextInputType.numberWithOptions(
                                    decimal: true),
                                decoration: InputDecoration(
                                  labelText: '${_taxType.toUpperCase()} Amount (₹) *',
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Total Settlement: ${ErpFormat.currency(voucherAmt + (double.tryParse(_taxAmtCtrl.text) ?? 0))}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _narrationCtrl,
                      decoration: const InputDecoration(labelText: 'Narration'),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Auto Post immediately'),
                      value: _autoPost,
                      onChanged: (v) => setState(() => _autoPost = v),
                    ),
                  ],
                ),
              ),
            ),
            if (_openBills.isNotEmpty) ...[
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'BILL-WISE ALLOCATION (${ErpFormat.currency(totalAllocated)} / ${ErpFormat.currency(voucherAmt)})',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink500),
                      ),
                      const SizedBox(height: 8),
                      for (final bill in _openBills) ...[
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _allocMap.containsKey(bill['id'].toString()),
                          title: Text(bill['doc_no']?.toString() ?? ''),
                          subtitle: Text(
                            'Outstanding: ${ErpFormat.currency(ErpFormat.toDouble(bill['outstanding_amount']))}',
                          ),
                          onChanged: (checked) {
                            final bid = bill['id'].toString();
                            final out = ErpFormat.toDouble(
                                bill['outstanding_amount']);
                            if (checked == true) {
                              final rem = voucherAmt - totalAllocated;
                              if (voucherAmt > 0 && rem <= 0) {
                                showErpSnack(
                                  context,
                                  'Allocated amount cannot exceed entered voucher amount.',
                                  isError: true,
                                );
                                return;
                              }
                              final alloc = voucherAmt > 0
                                  ? (out < rem ? out : rem)
                                  : out;
                              setState(() => _allocMap[bid] = alloc);
                            } else {
                              setState(() => _allocMap.remove(bid));
                            }
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: ElevatedButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save Voucher'),
          ),
        ),
      ),
    );
  }
}
