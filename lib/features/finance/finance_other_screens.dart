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
import 'cash_bank_vouchers_screen.dart';
import 'expenses_screen.dart';

class FinanceHubScreen extends ConsumerWidget {
  const FinanceHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final cards = [
      if (auth.can('cash_bank_voucher.view'))
        (
          title: 'Receipts, Payments & Contra',
          subtitle: 'Bill-wise allocation, cash/bank/UPI & cheque vouchers',
          icon: Icons.payments_outlined,
          color: AppColors.primary,
          bg: AppColors.primarySoft,
          page: const CashBankVouchersScreen(),
        ),
      if (auth.can('expense.view'))
        (
          title: 'Expenses',
          subtitle: 'Direct & indirect expenses, categories, GST & receipts',
          icon: Icons.receipt_long_outlined,
          color: AppColors.rose600,
          bg: AppColors.rose50,
          page: const ExpensesScreen(),
        ),
      if (auth.can('journal_voucher.view'))
        (
          title: 'Journal Vouchers',
          subtitle: 'Balanced Dr = Cr manual accounting entries',
          icon: Icons.menu_book_outlined,
          color: AppColors.indigo600,
          bg: AppColors.indigo50,
          page: const JournalVouchersScreen(),
        ),
      if (auth.can('chart_of_accounts.view'))
        (
          title: 'Cash & Bank Accounts',
          subtitle: 'Balances, OD/CC limits, IFSC & UPI accounts',
          icon: Icons.account_balance_outlined,
          color: AppColors.emerald600,
          bg: AppColors.emerald50,
          page: const BankAccountsScreen(),
        ),
      if (auth.can('cash_bank_voucher.view'))
        (
          title: 'Cheque / PDC Register',
          subtitle: 'Deposit, Clear or Bounce cheques with auto-reversal',
          icon: Icons.receipt_outlined,
          color: AppColors.amber700,
          bg: AppColors.amber50,
          page: const ChequeRegisterScreen(),
        ),
      if (auth.can('bank_reconciliation.manage'))
        (
          title: 'Bank Reconciliation',
          subtitle: 'Match, auto-match or ignore unmatched bank lines',
          icon: Icons.compare_arrows_rounded,
          color: AppColors.rose600,
          bg: AppColors.rose50,
          page: const BankReconciliationScreen(),
        ),
    ];

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: cards.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final c = cards[i];
        return Card(
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(c.icon, color: c.color),
            ),
            title: Text(c.title,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(c.subtitle, style: const TextStyle(fontSize: 12.5)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => c.page),
            ),
          ),
        );
      },
    );
  }
}

class BankAccountsScreen extends StatefulWidget {
  const BankAccountsScreen({super.key});

  @override
  State<BankAccountsScreen> createState() => _BankAccountsScreenState();
}

class _BankAccountsScreenState extends State<BankAccountsScreen> {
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
      final rows = await ErpServices.list('/bank-accounts');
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
      appBar: AppBar(title: const Text('Cash & Bank Accounts')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? const EmptyStateView(
                  icon: Icons.account_balance_outlined,
                  title: 'No bank accounts found',
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _rows.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final r = _rows[i];
                      return Card(
                        child: ListTile(
                          title: Text(r['name']?.toString() ?? '—',
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            '${ErpFormat.titleize(r['account_type']?.toString())} ${r['bank_name'] != null ? '• ${r['bank_name']}' : ''}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Text(
                            ErpFormat.currency(ErpFormat.toDouble(
                                r['book_balance'] ?? r['balance'])),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

class JournalVouchersScreen extends ConsumerStatefulWidget {
  const JournalVouchersScreen({super.key});

  @override
  ConsumerState<JournalVouchersScreen> createState() =>
      _JournalVouchersScreenState();
}

class _JournalVouchersScreenState extends ConsumerState<JournalVouchersScreen> {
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
      final rows = await ErpServices.list('/journal-vouchers');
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
      appBar: AppBar(title: const Text('Journal Vouchers')),
      floatingActionButton: auth.can('journal_voucher.create')
          ? FloatingActionButton.extended(
              onPressed: () async {
                final ok = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const _JournalVoucherFormScreen()),
                );
                if (ok == true) _load();
              },
              icon: const Icon(Icons.add),
              label: const Text('New Journal'),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? const EmptyStateView(
                  icon: Icons.menu_book_outlined,
                  title: 'No journal vouchers yet',
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                    itemCount: _rows.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final r = _rows[i];
                      return Card(
                        child: ListTile(
                          title: Row(
                            children: [
                              Text(r['entry_no']?.toString() ?? r['doc_no']?.toString() ?? '—',
                                  style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.w700)),
                              const Spacer(),
                              Text(
                                ErpFormat.currency(
                                    ErpFormat.toDouble(r['total_debit'])),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                          subtitle: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${ErpFormat.date((r['entry_date'] ?? r['doc_date'])?.toString())} • ${r['narration'] ?? ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              StatusBadge(
                                  status: r['status']?.toString() ?? 'posted'),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

class _JournalLineDraft {
  String accountId = '';
  String accountLabel = '';
  String debitText = '0';
  String creditText = '0';
}

class _JournalVoucherFormScreen extends ConsumerStatefulWidget {
  const _JournalVoucherFormScreen();

  @override
  ConsumerState<_JournalVoucherFormScreen> createState() =>
      _JournalVoucherFormScreenState();
}

class _JournalVoucherFormScreenState
    extends ConsumerState<_JournalVoucherFormScreen> {
  final _narrationCtrl = TextEditingController();
  late String _docDate;
  String _seriesId = '';
  final List<_JournalLineDraft> _lines = [_JournalLineDraft(), _JournalLineDraft()];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _docDate = ref.read(authProvider).defaultDocDate;
    ErpServices.list('/voucher-series', params: {'voucher_type': 'journal'})
        .then((s) {
      if (mounted && s.isNotEmpty) {
        setState(() => _seriesId = s.first['id'].toString());
      }
    }).catchError((_) {});
  }

  Future<void> _save() async {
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
    final check = ErpValidators.validateJournalLines(
      _lines
          .map((l) => (
                accountId: l.accountId,
                debit: double.tryParse(l.debitText) ?? 0,
                credit: double.tryParse(l.creditText) ?? 0,
              ))
          .toList(),
    );
    if (check != null) {
      showErpSnack(context, check, isError: true);
      return;
    }

    setState(() => _saving = true);
    try {
      await ErpServices.post('/journal-vouchers', {
        if (_seriesId.isNotEmpty) 'voucher_series_id': _seriesId,
        'entry_date': _docDate,
        'doc_date': _docDate,
        'narration': _narrationCtrl.text.trim().isEmpty
            ? 'Manual Journal Entry'
            : _narrationCtrl.text.trim(),
        'lines': _lines
            .map((l) => {
                  'account_id': l.accountId,
                  'debit': double.tryParse(l.debitText) ?? 0,
                  'credit': double.tryParse(l.creditText) ?? 0,
                })
            .toList(),
      });
      if (mounted) {
        showErpSnack(context, 'Journal voucher posted.');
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
    final totalDr = _lines.fold(0.0, (s, l) => s + (double.tryParse(l.debitText) ?? 0));
    final totalCr = _lines.fold(0.0, (s, l) => s + (double.tryParse(l.creditText) ?? 0));
    final balanced = (totalDr - totalCr).abs() <= 0.01 && totalDr > 0;

    return Scaffold(
      appBar: AppBar(title: const Text('New Journal Voucher')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  DatePickerField(
                    label: 'Entry Date *',
                    value: _docDate,
                    minDate: ErpFormat.toLocalYmd(fy?['start_date']?.toString()),
                    maxDate: ErpFormat.toLocalYmd(fy?['end_date']?.toString()),
                    onChanged: (d) => setState(() => _docDate = d),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _narrationCtrl,
                    decoration: const InputDecoration(labelText: 'Narration'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _lines.length; i++) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    AsyncPickerField(
                      label: 'Account (Line ${i + 1}) *',
                      valueId: _lines[i].accountId,
                      valueLabel: _lines[i].accountLabel,
                      fetchOptions: (q) => MasterPickers.accounts(q),
                      onSelected: (opt) => setState(() {
                        _lines[i].accountId = opt.id;
                        _lines[i].accountLabel = opt.label;
                      }),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            initialValue: _lines[i].debitText,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(labelText: 'Debit'),
                            onChanged: (v) {
                              _lines[i].debitText = v;
                              setState(() {});
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            initialValue: _lines[i].creditText,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration:
                                const InputDecoration(labelText: 'Credit'),
                            onChanged: (v) {
                              _lines[i].creditText = v;
                              setState(() {});
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          OutlinedButton.icon(
            onPressed: () => setState(() => _lines.add(_JournalLineDraft())),
            icon: const Icon(Icons.add),
            label: const Text('Add Line'),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: balanced ? AppColors.emerald50 : AppColors.amber50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: balanced ? AppColors.emerald200 : AppColors.amber200),
            ),
            child: Text(
              'Dr: ${ErpFormat.currency(totalDr)}  •  Cr: ${ErpFormat.currency(totalCr)} ${balanced ? '✓ Balanced' : '• Difference: ${ErpFormat.currency((totalDr - totalCr).abs())}'}',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: balanced ? AppColors.emerald600 : AppColors.amber700,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: ElevatedButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Posting…' : 'Post Journal Voucher'),
          ),
        ),
      ),
    );
  }
}

class ChequeRegisterScreen extends StatefulWidget {
  const ChequeRegisterScreen({super.key});

  @override
  State<ChequeRegisterScreen> createState() => _ChequeRegisterScreenState();
}

class _ChequeRegisterScreenState extends State<ChequeRegisterScreen> {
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
      final rows = await ErpServices.list('/cheques');
      if (mounted) setState(() => _rows = rows);
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _updateStatus(String id, String status, {String? reason}) async {
    try {
      await ErpServices.post('/cheques/$id/status', {
        'cheque_status': status,
        if (reason != null) 'bounce_reason': reason,
      });
      _load();
      if (mounted) showErpSnack(context, 'Cheque updated to $status.');
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cheque / PDC Register')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? const EmptyStateView(
                  icon: Icons.receipt_outlined,
                  title: 'No cheques in register',
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _rows.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final c = _rows[i];
                    final status = c['cheque_status']?.toString() ?? 'pending';
                    return Card(
                      child: ListTile(
                        title: Text(
                          'Cheque #${c['reference_no'] ?? c['cheque_no'] ?? '—'} • ${ErpFormat.currency(ErpFormat.toDouble(c['amount']))}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                            '${c['party']?['name'] ?? '—'} • ${ErpFormat.date(c['doc_date']?.toString())}'),
                        trailing: StatusBadge(status: status),
                        onTap: () {
                          showModalBottomSheet(
                            context: context,
                            builder: (ctx) => Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  ElevatedButton(
                                    onPressed: () {
                                      Navigator.pop(ctx);
                                      _updateStatus(c['id'].toString(), 'cleared');
                                    },
                                    child: const Text('Mark Cleared'),
                                  ),
                                  const SizedBox(height: 8),
                                  OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.rose600),
                                    onPressed: () async {
                                      Navigator.pop(ctx);
                                      final reason = await showReasonDialog(
                                        context,
                                        title: 'Bounce Cheque',
                                        hint: 'Bounce reason *',
                                      );
                                      if (reason != null) {
                                        _updateStatus(
                                            c['id'].toString(), 'bounced',
                                            reason: reason);
                                      }
                                    },
                                    child: const Text('Mark Bounced'),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
    );
  }
}

class BankReconciliationScreen extends StatefulWidget {
  const BankReconciliationScreen({super.key});

  @override
  State<BankReconciliationScreen> createState() =>
      _BankReconciliationScreenState();
}

class _BankReconciliationScreenState extends State<BankReconciliationScreen> {
  List<Map<String, dynamic>> _lines = const [];
  String _bankAccId = '';
  String _bankAccLabel = '';
  bool _loading = false;

  Future<void> _loadUnmatched() async {
    if (_bankAccId.isEmpty) return;
    setState(() => _loading = true);
    try {
      final rows = await ErpServices.list('/bank-reconciliation/unmatched',
          params: {'bank_account_id': _bankAccId});
      if (mounted) setState(() => _lines = rows);
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bank Reconciliation')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            AsyncPickerField(
              label: 'Select Bank Account',
              valueId: _bankAccId,
              valueLabel: _bankAccLabel,
              fetchOptions: (q) => MasterPickers.accounts(q, cashBankOnly: true),
              onSelected: (opt) {
                setState(() {
                  _bankAccId = opt.id;
                  _bankAccLabel = opt.label;
                });
                _loadUnmatched();
              },
            ),
            if (_bankAccId.isNotEmpty) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () async {
                    try {
                      await ErpServices.post('/bank-reconciliation/auto-match',
                          {'bank_account_id': _bankAccId});
                      _loadUnmatched();
                      if (mounted) showErpSnack(context, 'Auto-match completed.');
                    } catch (e) {
                      if (mounted) {
                        showErpSnack(context, apiErrorMessage(e), isError: true);
                      }
                    }
                  },
                  child: const Text('Auto-Match Statement Lines'),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _lines.isEmpty
                      ? const EmptyStateView(
                          icon: Icons.compare_arrows_rounded,
                          title: 'No unmatched bank statement lines',
                        )
                      : ListView.separated(
                          itemCount: _lines.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final l = _lines[i];
                            return Card(
                              child: ListTile(
                                title: Text(l['description']?.toString() ?? '—',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13)),
                                subtitle: Text(
                                    '${ErpFormat.date(l['txn_date']?.toString())} • ${ErpFormat.currency(ErpFormat.toDouble(l['amount']))}'),
                                trailing: TextButton(
                                  onPressed: () async {
                                    await ErpServices.post(
                                        '/bank-reconciliation/${l['id']}/ignore');
                                    _loadUnmatched();
                                  },
                                  child: const Text('Ignore'),
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
