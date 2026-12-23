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
import '../../widgets/quick_create_sheets.dart';
import '../../widgets/ui_kit.dart';

class ExpensesScreen extends ConsumerStatefulWidget {
  const ExpensesScreen({super.key});

  @override
  ConsumerState<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends ConsumerState<ExpensesScreen> {
  List<Map<String, dynamic>> _rows = const [];
  List<Map<String, dynamic>> _categories = const [];
  Map<String, dynamic> _summary = const {};
  bool _loading = true;
  String _search = '';
  String _payFilter = ''; // '' | paid | unpaid
  String _typeFilter = ''; // '' | direct_expense | indirect_expense

  @override
  void initState() {
    super.initState();
    _load();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final rows = await ErpServices.list('/expenses/categories');
      if (mounted) setState(() => _categories = rows);
    } catch (_) {}
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final raw = await ErpServices.report('/expenses', params: {
        if (_search.isNotEmpty) 'search': _search,
        if (_payFilter.isNotEmpty) 'payment_status': _payFilter,
        if (_typeFilter.isNotEmpty) 'account_type': _typeFilter,
        'per_page': 50,
      });
      final rows = ApiClient.extractList(raw)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      final summary = (raw is Map && raw['summary'] is Map)
          ? Map<String, dynamic>.from(raw['summary'] as Map)
          : <String, dynamic>{};
      if (mounted) {
        setState(() {
          _rows = rows;
          _summary = summary;
        });
      }
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openForm([Map<String, dynamic>? existing]) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ExpenseFormScreen(
          existing: existing,
          categories: _categories,
          onCategoriesChanged: _loadCategories,
        ),
      ),
    );
    if (ok == true) _load();
  }

  Future<void> _openCategoriesSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ExpenseCategoriesSheet(
        onChanged: () {
          _loadCategories();
          _load();
        },
      ),
    );
  }

  Future<void> _openDetail(String id) async {
    try {
      final doc = await ErpServices.get('/expenses/$id');
      if (!mounted) return;
      final auth = ref.read(authProvider);
      final status = doc['status']?.toString() ?? 'draft';
      final items = (doc['items'] is List) ? doc['items'] as List : const [];
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => Padding(
          padding: const EdgeInsets.all(18),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      doc['doc_no']?.toString() ?? 'Expense',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'monospace',
                      ),
                    ),
                    const Spacer(),
                    StatusBadge(status: status),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Date: ${ErpFormat.date(doc['doc_date']?.toString())}'),
                Text('Payment: ${ErpFormat.titleize(doc['payment_status']?.toString())}'),
                if (doc['payment_status'] == 'paid')
                  Text('Paid From: ${doc['cash_bank_account']?['name'] ?? '—'}')
                else
                  Text('Payable To: ${doc['party']?['name'] ?? '—'}'),
                if ((doc['reference_no']?.toString() ?? '').isNotEmpty)
                  Text('Ref #: ${doc['reference_no']}'),
                const Divider(height: 20),
                for (final raw in items) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${raw['expense_account']?['name'] ?? 'Category'}${raw['description'] != null ? ' • ${raw['description']}' : ''}',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      Text(
                        ErpFormat.currency(
                            ErpFormat.toDouble(raw['line_total'] ?? raw['amount'])),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                ],
                const Divider(height: 20),
                Row(
                  children: [
                    const Text('Total Expense',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text(
                      ErpFormat.currency(ErpFormat.toDouble(doc['total_amount'])),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (status != 'reversed')
                  Row(
                    children: [
                      if (auth.can('expense.edit'))
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _openForm(doc);
                            },
                            child: const Text('Edit'),
                          ),
                        ),
                      if (status == 'draft' && auth.can('expense.post')) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              try {
                                await ErpServices.post('/expenses/$id/post');
                                if (ctx.mounted) Navigator.pop(ctx);
                                _load();
                                if (mounted) {
                                  showErpSnack(context, 'Expense posted.');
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
                      ],
                      if (status == 'posted' && auth.can('expense.cancel')) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.rose600),
                            onPressed: () async {
                              final reason = await showReasonDialog(
                                context,
                                title: 'Reverse Expense',
                                hint: 'Reason *',
                              );
                              if (reason == null) return;
                              try {
                                await ErpServices.post(
                                    '/expenses/$id/reverse', {'reason': reason});
                                if (ctx.mounted) Navigator.pop(ctx);
                                _load();
                                if (mounted) {
                                  showErpSnack(context, 'Expense reversed.');
                                }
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
                    ],
                  ),
                if (status == 'draft' && auth.can('expense.delete')) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    style:
                        TextButton.styleFrom(foregroundColor: AppColors.rose600),
                    onPressed: () async {
                      final ok = await showConfirmDialog(
                        context,
                        title: 'Delete Draft Expense',
                        message: 'Delete ${doc['doc_no']}?',
                        confirmLabel: 'Delete',
                        isDestructive: true,
                      );
                      if (!ok) return;
                      try {
                        await ErpServices.delete('/expenses/$id');
                        if (ctx.mounted) Navigator.pop(ctx);
                        _load();
                        if (mounted) {
                          showErpSnack(context, 'Draft expense deleted.');
                        }
                      } catch (e) {
                        if (mounted) {
                          showErpSnack(context, apiErrorMessage(e),
                              isError: true);
                        }
                      }
                    },
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Delete Draft'),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final totalAmt = ErpFormat.toDouble(_summary['total_amount']);
    final directAmt = ErpFormat.toDouble(_summary['direct_amount']);
    final indirectAmt = ErpFormat.toDouble(_summary['indirect_amount']);
    final paidAmt = ErpFormat.toDouble(_summary['paid_amount']);
    final unpaidAmt = ErpFormat.toDouble(_summary['unpaid_amount']);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expenses'),
        actions: [
          IconButton(
            tooltip: 'Expense Categories',
            icon: const Icon(Icons.category_outlined),
            onPressed: _openCategoriesSheet,
          ),
        ],
      ),
      floatingActionButton: auth.can('expense.create')
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add),
              label: const Text('New Expense'),
            )
          : null,
      body: Column(
        children: [
          // KPI Summary strip
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _KpiChip(
                    label: 'Total',
                    value: ErpFormat.currency(totalAmt),
                    sub: 'D: ${ErpFormat.compactCurrency(directAmt)} • I: ${ErpFormat.compactCurrency(indirectAmt)}',
                    color: AppColors.ink900,
                    bg: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  _KpiChip(
                    label: 'Paid',
                    value: ErpFormat.currency(paidAmt),
                    color: AppColors.emerald600,
                    bg: AppColors.emerald50,
                  ),
                  const SizedBox(width: 8),
                  _KpiChip(
                    label: 'Unpaid',
                    value: ErpFormat.currency(unpaidAmt),
                    color: AppColors.amber700,
                    bg: AppColors.amber50,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search expense #, category, vendor…',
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
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
            child: _ExpenseFilterTabs(
              payFilter: _payFilter,
              typeFilter: _typeFilter,
              onPayChanged: (val) {
                if (_payFilter == val) return;
                setState(() => _payFilter = val);
                _load();
              },
              onTypeChanged: (val) {
                final next = _typeFilter == val ? '' : val;
                if (_typeFilter == next) return;
                setState(() => _typeFilter = next);
                _load();
              },
              onReset: () {
                setState(() {
                  _payFilter = '';
                  _typeFilter = '';
                });
                _load();
              },
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _rows.isEmpty
                    ? EmptyStateView(
                        icon: Icons.receipt_long_outlined,
                        title: 'No expenses recorded yet',
                        actionLabel:
                            auth.can('expense.create') ? 'Add Expense' : null,
                        onAction:
                            auth.can('expense.create') ? () => _openForm() : null,
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 88),
                          itemCount: _rows.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final r = _rows[i];
                            final isDirect =
                                r['expense_account_type'] == 'direct_expense';
                            return Card(
                              child: ListTile(
                                onTap: () => _openDetail(r['id'].toString()),
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        r['expense_account_name']?.toString() ??
                                            'Expense',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                    Text(
                                      ErpFormat.currency(
                                          ErpFormat.toDouble(r['total_amount'])),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontFamily: 'monospace',
                                      ),
                                    ),
                                  ],
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${r['doc_no'] ?? ''} • ${ErpFormat.date(r['doc_date']?.toString())} • ${isDirect ? 'Direct' : 'Indirect'}',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                      StatusBadge(
                                        status: r['payment_status'] == 'paid'
                                            ? 'paid'
                                            : 'pending',
                                      ),
                                      const SizedBox(width: 4),
                                      StatusBadge(
                                        status:
                                            r['status']?.toString() ?? 'draft',
                                      ),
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

class _ExpenseFilterTabs extends StatelessWidget {
  final String payFilter;
  final String typeFilter;
  final ValueChanged<String> onPayChanged;
  final ValueChanged<String> onTypeChanged;
  final VoidCallback onReset;

  const _ExpenseFilterTabs({
    required this.payFilter,
    required this.typeFilter,
    required this.onPayChanged,
    required this.onTypeChanged,
    required this.onReset,
  });

  static const _payTabs = [
    (value: '', label: 'All', icon: Icons.receipt_long_rounded, color: AppColors.primary),
    (value: 'paid', label: 'Paid', icon: Icons.verified_rounded, color: AppColors.emerald600),
    (value: 'unpaid', label: 'Unpaid', icon: Icons.schedule_rounded, color: AppColors.amber700),
  ];

  static const _typeTabs = [
    (
      value: '',
      label: 'All Types',
      dotColor: AppColors.ink500,
      activeBg: Color(0xFFF1F5F9),
      activeBorder: AppColors.borderStrong,
      activeText: AppColors.ink900,
    ),
    (
      value: 'direct_expense',
      label: 'Direct',
      dotColor: AppColors.indigo600,
      activeBg: AppColors.indigo50,
      activeBorder: Color(0xFFC7D2FE),
      activeText: AppColors.indigo600,
    ),
    (
      value: 'indirect_expense',
      label: 'Indirect',
      dotColor: AppColors.amber700,
      activeBg: AppColors.amber50,
      activeBorder: AppColors.amber200,
      activeText: AppColors.amber700,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final activeIndex = _payTabs
        .indexWhere((t) => t.value == payFilter)
        .clamp(0, _payTabs.length - 1);
    final hasAnyFilter = payFilter.isNotEmpty || typeFilter.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Sliding segmented tab bar for All / Paid / Unpaid
        Container(
          height: 44,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFEEF2F6),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final tabWidth = constraints.maxWidth / _payTabs.length;
              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    left: activeIndex * tabWidth,
                    top: 0,
                    bottom: 0,
                    width: tabWidth,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _payTabs[activeIndex].color.withValues(alpha: 0.18),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.ink900.withValues(alpha: 0.06),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                          BoxShadow(
                            color: _payTabs[activeIndex].color.withValues(alpha: 0.06),
                            blurRadius: 2,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (final tab in _payTabs)
                        Expanded(
                          child: _SegmentedTabItem(
                            label: tab.label,
                            icon: tab.icon,
                            selected: payFilter == tab.value,
                            activeColor: tab.color,
                            onTap: () => onPayChanged(tab.value),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        // Secondary pill filter row for Direct / Indirect expense type
        Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final opt in _typeTabs)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: _TypePill(
                          label: opt.label,
                          dotColor: opt.dotColor,
                          selected: typeFilter == opt.value,
                          activeBg: opt.activeBg,
                          activeBorder: opt.activeBorder,
                          activeText: opt.activeText,
                          onTap: () => onTypeChanged(opt.value),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (hasAnyFilter)
              TextButton.icon(
                onPressed: onReset,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.ink500,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: const Size(0, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.close_rounded, size: 14),
                label: const Text(
                  'Reset',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _SegmentedTabItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  const _SegmentedTabItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? activeColor : AppColors.ink500;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        splashColor: activeColor.withValues(alpha: 0.08),
        highlightColor: Colors.transparent,
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                child: Icon(icon, size: 15, color: fg),
              ),
              const SizedBox(width: 5),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? AppColors.ink900 : AppColors.ink500,
                  letterSpacing: 0.1,
                ),
                child: Text(label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  final String label;
  final Color dotColor;
  final bool selected;
  final Color activeBg;
  final Color activeBorder;
  final Color activeText;
  final VoidCallback onTap;

  const _TypePill({
    required this.label,
    required this.dotColor,
    required this.selected,
    required this.activeBg,
    required this.activeBorder,
    required this.activeText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: selected ? activeBg : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? activeBorder : AppColors.border,
              width: selected ? 1.2 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: dotColor.withValues(alpha: 0.10),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: selected ? dotColor : AppColors.ink400,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? activeText : AppColors.ink700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiChip extends StatelessWidget {
  final String label;
  final String value;
  final String? sub;
  final Color color;
  final Color bg;

  const _KpiChip({
    required this.label,
    required this.value,
    this.sub,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(),
              style: TextStyle(
                  fontSize: 10, fontWeight: FontWeight.w700, color: color)),
          Text(value,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'monospace',
                  color: color)),
          if (sub != null)
            Text(sub!,
                style: const TextStyle(
                    fontSize: 10, color: AppColors.ink500)),
        ],
      ),
    );
  }
}

class _ExpenseLineDraft {
  String accountId;
  String description;
  String hsnSac;
  String amountText;
  String gstRate;

  _ExpenseLineDraft({
    this.accountId = '',
    this.description = '',
    this.hsnSac = '',
    this.amountText = '',
    this.gstRate = '0',
  });
}

class ExpenseFormScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic>? existing;
  final List<Map<String, dynamic>> categories;
  final VoidCallback onCategoriesChanged;

  const ExpenseFormScreen({
    super.key,
    this.existing,
    required this.categories,
    required this.onCategoriesChanged,
  });

  @override
  ConsumerState<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends ConsumerState<ExpenseFormScreen> {
  final _refCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  List<Map<String, dynamic>> _seriesList = const [];
  List<Map<String, dynamic>> _categories = [];
  String _seriesId = '';
  late String _docDate;
  String _paymentStatus = 'paid';
  String _cashBankAccId = '';
  String _cashBankAccLabel = '';
  String _partyId = '';
  String _partyLabel = '';
  String _paymentMode = 'cash';
  bool _isGst = false;
  String _posStateCode = '24';
  bool _autoPost = true;
  bool _saving = false;
  late List<_ExpenseLineDraft> _lines;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authProvider);
    final e = widget.existing;
    _categories = List<Map<String, dynamic>>.from(widget.categories);
    _docDate = e?['doc_date'] != null
        ? e!['doc_date'].toString().substring(0, 10)
        : auth.defaultDocDate;
    _seriesId = e?['voucher_series_id']?.toString() ?? '';
    _paymentStatus = e?['payment_status']?.toString() ?? 'paid';
    _cashBankAccId = e?['cash_bank_account_id']?.toString() ?? '';
    _cashBankAccLabel = e?['cash_bank_account']?['name']?.toString() ?? '';
    _partyId = e?['party_id']?.toString() ?? '';
    _partyLabel = e?['party']?['name']?.toString() ?? '';
    _paymentMode = e?['payment_mode']?.toString() ?? 'cash';
    _refCtrl.text = e?['reference_no']?.toString() ?? '';
    _notesCtrl.text = e?['notes']?.toString() ?? '';
    _isGst = e?['is_gst'] == true;
    _posStateCode = e?['place_of_supply_state_code']?.toString() ??
        auth.activeCompany?['state_code']?.toString() ??
        '24';

    if (e != null && e['items'] is List && (e['items'] as List).isNotEmpty) {
      _lines = (e['items'] as List).map((raw) {
        final it = raw as Map;
        return _ExpenseLineDraft(
          accountId: it['expense_account_id']?.toString() ?? '',
          description: it['description']?.toString() ?? '',
          hsnSac: it['hsn_sac_code']?.toString() ?? '',
          amountText: (it['amount'] ?? '').toString(),
          gstRate: (it['gst_rate'] ?? 0).toString(),
        );
      }).toList();
    } else {
      _lines = [_ExpenseLineDraft()];
    }

    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      final series = await ErpServices.list(
        '/voucher-series',
        params: {'voucher_type': 'expense'},
      );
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
      });
      if (_categories.isEmpty) {
        final cats = await ErpServices.list('/expenses/categories',
            params: {'active_only': 1});
        if (mounted) setState(() => _categories = cats);
      }
    } catch (_) {}
  }

  Future<void> _refreshCategories() async {
    final cats =
        await ErpServices.list('/expenses/categories', params: {'active_only': 1});
    if (mounted) setState(() => _categories = cats);
    widget.onCategoriesChanged();
  }

  @override
  void dispose() {
    _refCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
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
    if (_seriesId.isEmpty) {
      showErpSnack(context, 'Select a voucher series.', isError: true);
      return;
    }
    if (_paymentStatus == 'paid' && _cashBankAccId.isEmpty) {
      showErpSnack(context, 'Select a Cash / Bank account.', isError: true);
      return;
    }
    if (_paymentStatus == 'unpaid' && _partyId.isEmpty) {
      showErpSnack(context, 'Select a Vendor / Party for unpaid expense.',
          isError: true);
      return;
    }
    for (var i = 0; i < _lines.length; i++) {
      final l = _lines[i];
      if (l.accountId.isEmpty) {
        showErpSnack(context, 'Line ${i + 1}: Select an expense category.',
            isError: true);
        return;
      }
      if ((double.tryParse(l.amountText) ?? 0) <= 0) {
        showErpSnack(context, 'Line ${i + 1}: Enter amount > 0.',
            isError: true);
        return;
      }
    }

    setState(() => _saving = true);
    try {
      final payload = {
        'voucher_series_id': _seriesId,
        'doc_date': _docDate,
        'payment_status': _paymentStatus,
        'cash_bank_account_id':
            _paymentStatus == 'paid' ? _cashBankAccId : null,
        'party_id': _partyId.isEmpty ? null : _partyId,
        'payment_mode': _paymentStatus == 'paid' ? _paymentMode : null,
        'reference_no':
            _refCtrl.text.trim().isEmpty ? null : _refCtrl.text.trim(),
        'is_gst': _isGst,
        'place_of_supply_state_code': _isGst ? _posStateCode : null,
        'notes': _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        'auto_post': _autoPost,
        'items': _lines
            .map((l) => {
                  'expense_account_id': l.accountId,
                  'description':
                      l.description.trim().isEmpty ? null : l.description.trim(),
                  'hsn_sac_code':
                      l.hsnSac.trim().isEmpty ? null : l.hsnSac.trim(),
                  'amount': double.tryParse(l.amountText) ?? 0,
                  'gst_rate': _isGst ? (double.tryParse(l.gstRate) ?? 0) : 0,
                })
            .toList(),
      };
      if (_isEdit) {
        await ErpServices.put('/expenses/${widget.existing!['id']}', payload);
      } else {
        await ErpServices.post('/expenses', payload);
      }
      if (mounted) {
        showErpSnack(context, _isEdit ? 'Expense updated.' : 'Expense saved.');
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
    final activeCats =
        _categories.where((c) => c['is_active'] != false).toList();
    final total = _lines.fold(0.0, (s, l) {
      final amt = double.tryParse(l.amountText) ?? 0;
      final gst = _isGst ? amt * (double.tryParse(l.gstRate) ?? 0) / 100 : 0.0;
      return s + amt + gst;
    });

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Expense' : 'New Expense')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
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
                    onChanged: _isEdit
                        ? null
                        : (v) => setState(() => _seriesId = v ?? ''),
                  ),
                  const SizedBox(height: 12),
                  DatePickerField(
                    label: 'Expense Date *',
                    value: _docDate,
                    minDate: ErpFormat.toLocalYmd(fy?['start_date']?.toString()),
                    maxDate: ErpFormat.toLocalYmd(fy?['end_date']?.toString()),
                    onChanged: (d) => setState(() => _docDate = d),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _paymentStatus,
                    decoration:
                        const InputDecoration(labelText: 'Payment Status *'),
                    items: const [
                      DropdownMenuItem(
                          value: 'paid', child: Text('Paid (Cash / Bank)')),
                      DropdownMenuItem(
                          value: 'unpaid',
                          child: Text('Unpaid (Vendor Payable)')),
                    ],
                    onChanged: (v) =>
                        setState(() => _paymentStatus = v ?? 'paid'),
                  ),
                  const SizedBox(height: 12),
                  if (_paymentStatus == 'paid') ...[
                    AsyncPickerField(
                      label: 'Paid From (Cash / Bank) *',
                      valueId: _cashBankAccId,
                      valueLabel: _cashBankAccLabel,
                      fetchOptions: (q) =>
                          MasterPickers.accounts(q, cashBankOnly: true),
                      onSelected: (opt) => setState(() {
                        _cashBankAccId = opt.id;
                        _cashBankAccLabel = opt.label;
                      }),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _paymentMode,
                      decoration: const InputDecoration(labelText: 'Mode'),
                      items: const [
                        DropdownMenuItem(value: 'cash', child: Text('Cash')),
                        DropdownMenuItem(
                            value: 'bank_transfer',
                            child: Text('Bank Transfer')),
                        DropdownMenuItem(value: 'upi', child: Text('UPI')),
                        DropdownMenuItem(value: 'card', child: Text('Card')),
                        DropdownMenuItem(value: 'cheque', child: Text('Cheque')),
                        DropdownMenuItem(value: 'other', child: Text('Other')),
                      ],
                      onChanged: (v) =>
                          setState(() => _paymentMode = v ?? 'cash'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  AsyncPickerField(
                    label: _paymentStatus == 'unpaid'
                        ? 'Vendor / Payee *'
                        : 'Vendor / Payee (Optional)',
                    valueId: _partyId,
                    valueLabel: _partyLabel,
                    fetchOptions: MasterPickers.vendors,
                    quickCreateLabel: 'New Vendor',
                    onQuickCreate: () =>
                        QuickCreateSheets.party(context, defaultType: 'vendor'),
                    onSelected: (opt) => setState(() {
                      _partyId = opt.id;
                      _partyLabel = opt.label;
                    }),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _refCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Bill / Ref #'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('GST Applicable (Input Credit)'),
                    value: _isGst,
                    onChanged: (v) => setState(() => _isGst = v),
                  ),
                  if (_isGst)
                    DropdownButtonFormField<String>(
                      value: kIndianStates.any((s) => s.code == _posStateCode)
                          ? _posStateCode
                          : '24',
                      decoration:
                          const InputDecoration(labelText: 'Place of Supply'),
                      items: kIndianStates
                          .map((s) => DropdownMenuItem(
                                value: s.code,
                                child: Text(s.label),
                              ))
                          .toList(),
                      onChanged: (v) =>
                          setState(() => _posStateCode = v ?? '24'),
                    ),
                  TextFormField(
                    controller: _notesCtrl,
                    decoration: const InputDecoration(labelText: 'Notes'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Post immediately to P&L & ledger'),
                    value: _autoPost,
                    onChanged: (v) => setState(() => _autoPost = v),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text('Expense Lines',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const Spacer(),
              TextButton.icon(
                onPressed: () async {
                  await showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    shape: const RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    builder: (_) =>
                        ExpenseCategoriesSheet(onChanged: _refreshCategories),
                  );
                },
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add Category'),
              ),
            ],
          ),
          for (var i = 0; i < _lines.length; i++) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: activeCats.any(
                                    (c) => c['id'].toString() == _lines[i].accountId)
                                ? _lines[i].accountId
                                : null,
                            decoration: const InputDecoration(
                                labelText: 'Category *', isDense: true),
                            items: activeCats
                                .map((c) => DropdownMenuItem(
                                      value: c['id'].toString(),
                                      child: Text(
                                        '${c['name']} (${c['account_type'] == 'direct_expense' ? 'Direct' : 'Indirect'})',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ))
                                .toList(),
                            onChanged: (v) =>
                                setState(() => _lines[i].accountId = v ?? ''),
                          ),
                        ),
                        if (_lines.length > 1)
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: AppColors.rose600, size: 20),
                            onPressed: () =>
                                setState(() => _lines.removeAt(i)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      initialValue: _lines[i].description,
                      decoration: const InputDecoration(
                          labelText: 'Description', isDense: true),
                      onChanged: (v) => _lines[i].description = v,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            initialValue: _lines[i].amountText,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                                labelText: 'Amount (₹) *', isDense: true),
                            onChanged: (v) {
                              _lines[i].amountText = v;
                              setState(() {});
                            },
                          ),
                        ),
                        if (_isGst) ...[
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 90,
                            child: DropdownButtonFormField<String>(
                              value: ['0', '5', '12', '18', '28']
                                      .contains(_lines[i].gstRate)
                                  ? _lines[i].gstRate
                                  : '0',
                              decoration: const InputDecoration(
                                  labelText: 'GST %', isDense: true),
                              items: ['0', '5', '12', '18', '28']
                                  .map((r) => DropdownMenuItem(
                                        value: r,
                                        child: Text('$r%'),
                                      ))
                                  .toList(),
                              onChanged: (v) => setState(
                                  () => _lines[i].gstRate = v ?? '0'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          OutlinedButton.icon(
            onPressed: () => setState(() => _lines.add(_ExpenseLineDraft())),
            icon: const Icon(Icons.add),
            label: const Text('Add Expense Line'),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('TOTAL',
                      style: TextStyle(fontSize: 10, color: AppColors.ink500)),
                  Text(
                    ErpFormat.currency(total),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving
                      ? 'Saving…'
                      : (_isEdit ? 'Update Expense' : 'Save Expense')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ExpenseCategoriesSheet extends StatefulWidget {
  final VoidCallback onChanged;
  const ExpenseCategoriesSheet({super.key, required this.onChanged});

  @override
  State<ExpenseCategoriesSheet> createState() => _ExpenseCategoriesSheetState();
}

class _ExpenseCategoriesSheetState extends State<ExpenseCategoriesSheet> {
  final _nameCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  String _type = 'indirect_expense';
  List<Map<String, dynamic>> _cats = const [];
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final rows = await ErpServices.list('/expenses/categories');
      if (mounted) setState(() => _cats = rows);
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      showErpSnack(context, 'Enter a category name.', isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await ErpServices.post('/expenses/categories', {
        'name': name,
        'account_type': _type,
        if (_codeCtrl.text.trim().isNotEmpty) 'code': _codeCtrl.text.trim(),
      });
      _nameCtrl.clear();
      _codeCtrl.clear();
      await _load();
      widget.onChanged();
      if (mounted) showErpSnack(context, 'Category "$name" added.');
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
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Expense Categories',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const Text(
              'Creates standard Direct / Indirect Expense ledgers synced with P&L & Expense Summary.',
              style: TextStyle(fontSize: 12, color: AppColors.ink500),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Category / Ledger Name *',
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _type,
                            decoration: const InputDecoration(
                                labelText: 'Type', isDense: true),
                            items: const [
                              DropdownMenuItem(
                                  value: 'direct_expense',
                                  child: Text('Direct Expense')),
                              DropdownMenuItem(
                                  value: 'indirect_expense',
                                  child: Text('Indirect Expense')),
                            ],
                            onChanged: (v) => setState(
                                () => _type = v ?? 'indirect_expense'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 96,
                          child: TextField(
                            controller: _codeCtrl,
                            decoration: const InputDecoration(
                                labelText: 'Code', isDense: true),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _saving ? null : _add,
                        child: Text(_saving ? 'Adding…' : 'Add Category'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.separated(
                      itemCount: _cats.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final c = _cats[i];
                        final isDirect = c['account_type'] == 'direct_expense';
                        final isSystem = c['is_system'] == true;
                        final usage =
                            int.tryParse(c['usage_count']?.toString() ?? '0') ??
                                0;
                        return ListTile(
                          dense: true,
                          title: Text(
                            c['name']?.toString() ?? '',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            isDirect ? 'Direct Expense' : 'Indirect Expense',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: isDirect
                                  ? AppColors.amber700
                                  : AppColors.ink500,
                            ),
                          ),
                          trailing: !isSystem && usage == 0
                              ? IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      size: 18, color: AppColors.rose600),
                                  onPressed: () async {
                                    try {
                                      await ErpServices.delete(
                                          '/expenses/categories/${c['id']}');
                                      await _load();
                                      widget.onChanged();
                                    } catch (e) {
                                      if (mounted) {
                                        showErpSnack(
                                            context, apiErrorMessage(e),
                                            isError: true);
                                      }
                                    }
                                  },
                                )
                              : null,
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
