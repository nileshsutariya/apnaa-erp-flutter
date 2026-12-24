import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/session_storage.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../services/erp_services.dart';
import '../../widgets/ui_kit.dart';

class _ReportDef {
  final String category;
  final String title;
  final String endpoint;
  const _ReportDef(this.category, this.title, this.endpoint);
}

const List<_ReportDef> _kReports = [
  _ReportDef('Final Results', 'Trial Balance', '/reports/trial-balance'),
  _ReportDef('Final Results', 'Trading & Profit & Loss', '/reports/profit-and-loss'),
  _ReportDef('Final Results', 'Balance Sheet', '/reports/balance-sheet'),
  _ReportDef('Account Books', 'Day Book', '/reports/day-book'),
  _ReportDef('Account Books', 'Cash Book', '/reports/cash-book'),
  _ReportDef('Account Books', 'Bank Book', '/reports/bank-book'),
  _ReportDef('Account Books', 'Journal Register', '/reports/journal-register'),
  _ReportDef('Account Books', 'Expense Summary', '/reports/expense-summary'),
  _ReportDef('Sales', 'Sales Register', '/reports/sales-register'),
  _ReportDef('Sales', 'Sales Summary (Invoice)', '/reports/sales-summary-invoice'),
  _ReportDef('Sales', 'Order Conversion', '/reports/sales-order-conversion'),
  _ReportDef('Sales', 'Unbilled Challans', '/reports/unbilled-challan'),
  _ReportDef('Purchase', 'Purchase Register', '/reports/purchase-register'),
  _ReportDef('Purchase', 'Purchase Summary', '/reports/purchase-summary'),
  _ReportDef('Purchase', 'Pending Purchase Orders', '/reports/pending-purchase-orders'),
  _ReportDef('Receivables & Payables', 'Outstanding Receivables', '/reports/outstanding-receivables'),
  _ReportDef('Receivables & Payables', 'Outstanding Payables', '/reports/outstanding-payables'),
  _ReportDef('Receivables & Payables', 'Party Outstanding Summary', '/reports/party-outstanding-summary'),
  _ReportDef('Inventory', 'Stock Summary', '/reports/stock-balance'),
  _ReportDef('Inventory', 'Item-wise Inventory', '/reports/itemwise-inventory'),
  _ReportDef('Inventory', 'Low Stock Summary', '/reports/low-stock'),
  _ReportDef('Inventory', 'Batch & Expiry Report', '/reports/batch-expiry'),
  _ReportDef('Inventory', 'Godown Stock Matrix', '/reports/godown-stock'),
  _ReportDef('GST & Tax', 'GSTR-1 Return', '/gst-reports/gstr1'),
  _ReportDef('GST & Tax', 'GSTR-3B Summary', '/gst-reports/gstr3b-summary'),
  _ReportDef('GST & Tax', 'HSN Summary', '/gst-reports/hsn-summary'),
  _ReportDef('GST & Tax', 'TDS Report', '/reports/tds-report'),
  _ReportDef('GST & Tax', 'TCS Report', '/reports/tcs-report'),
];

class ReportsHubScreen extends StatefulWidget {
  const ReportsHubScreen({super.key});

  @override
  State<ReportsHubScreen> createState() => _ReportsHubScreenState();
}

class _ReportsHubScreenState extends State<ReportsHubScreen> {
  String _search = '';
  String _cat = 'All';

  @override
  Widget build(BuildContext context) {
    final cats = ['All', ..._kReports.map((e) => e.category).toSet()];
    final filtered = _kReports.where((r) {
      if (_cat != 'All' && r.category != _cat) return false;
      if (_search.isNotEmpty &&
          !r.title.toLowerCase().contains(_search.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Reports & GST Suite')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search 28+ financial, inventory & GST reports…',
                prefixIcon: Icon(Icons.search, size: 18),
              ),
              onChanged: (v) => setState(() => _search = v.trim()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _ReportCategoryTabs(
              categories: cats,
              selected: _cat,
              counts: {
                for (final c in cats)
                  c: c == 'All'
                      ? _kReports.length
                      : _kReports.where((r) => r.category == c).length,
              },
              onChanged: (c) {
                if (_cat == c) return;
                setState(() => _cat = c);
              },
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final r = filtered[i];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.bar_chart_rounded,
                        color: AppColors.primary),
                    title: Text(r.title,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(r.category,
                        style: const TextStyle(fontSize: 12)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            _ReportViewerScreen(title: r.title, endpoint: r.endpoint),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportCategoryTabs extends StatelessWidget {
  final List<String> categories;
  final String selected;
  final Map<String, int> counts;
  final ValueChanged<String> onChanged;

  const _ReportCategoryTabs({
    required this.categories,
    required this.selected,
    required this.counts,
    required this.onChanged,
  });

  IconData _iconFor(String category) {
    switch (category) {
      case 'All':
        return Icons.grid_view_rounded;
      case 'Final Results':
        return Icons.account_balance_outlined;
      case 'Account Books':
        return Icons.menu_book_outlined;
      case 'Sales':
        return Icons.trending_up_rounded;
      case 'Purchase':
        return Icons.shopping_bag_outlined;
      case 'Receivables & Payables':
        return Icons.swap_horiz_rounded;
      case 'Inventory':
        return Icons.inventory_2_outlined;
      case 'GST & Tax':
        return Icons.receipt_long_outlined;
      default:
        return Icons.bar_chart_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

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
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: categories.map((cat) {
            final isSelected = selected == cat;
            final fg = isSelected ? scheme.primary : scheme.onSurfaceVariant;
            final count = counts[cat] ?? 0;

            return Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Semantics(
                button: true,
                selected: isSelected,
                label: '$cat reports, $count items',
                child: ExcludeSemantics(
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => onChanged(cat),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        constraints: const BoxConstraints(minHeight: 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color:
                              isSelected ? scheme.surface : Colors.transparent,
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
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(_iconFor(cat), size: 15, color: fg),
                            const SizedBox(width: 6),
                            Text(
                              cat,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontSize: 12.5,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: fg,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? scheme.primary.withValues(
                                        alpha: isDark ? 0.22 : 0.12,
                                      )
                                    : scheme.onSurfaceVariant.withValues(
                                        alpha: isDark ? 0.16 : 0.10,
                                      ),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$count',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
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
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _ReportViewerScreen extends StatefulWidget {
  final String title;
  final String endpoint;
  const _ReportViewerScreen({required this.title, required this.endpoint});

  @override
  State<_ReportViewerScreen> createState() => _ReportViewerScreenState();
}

class _ReportViewerScreenState extends State<_ReportViewerScreen> {
  static final NumberFormat _tbAmountFormat =
      NumberFormat('#,##,##0.00', 'en_IN');

  dynamic _data;
  bool _loading = true;
  String? _error;

  List<Map<String, dynamic>> _bookAccounts = const [];
  String? _selectedAccountId;
  bool _accountsLoaded = false;

  bool get _isCashBook => widget.endpoint == '/reports/cash-book';
  bool get _isBankBook => widget.endpoint == '/reports/bank-book';
  bool get _isCashOrBankBook => _isCashBook || _isBankBook;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _ensureBookAccountsLoaded() async {
    if (_accountsLoaded) return;
    _accountsLoaded = true;
    try {
      final rows = await ErpServices.list(
        '/chart-of-accounts',
        params: {'per_page': 200},
      );
      final primary = rows.where((a) {
        final t = (a['account_type'] ?? '').toString().toLowerCase();
        if (_isBankBook) {
          return t == 'bank' || a['is_bank_account'] == true;
        }
        return t == 'cash';
      }).toList();
      final byName = primary.isNotEmpty
          ? primary
          : rows.where((a) {
              final name = (a['name'] ?? '').toString().toLowerCase();
              return _isBankBook ? name.contains('bank') : name.contains('cash');
            }).toList();
      final accounts = byName.isNotEmpty
          ? byName
          : rows.where((a) {
              final t = (a['account_type'] ?? '').toString().toLowerCase();
              return t == 'cash' || t == 'bank' || a['is_bank_account'] == true;
            }).toList();
      accounts.sort((a, b) {
        final an = (a['name'] ?? '').toString().toLowerCase().trim();
        final bn = (b['name'] ?? '').toString().toLowerCase().trim();
        final target = _isBankBook ? 'bank' : 'cash';
        final aExact = an == target ? 0 : 1;
        final bExact = bn == target ? 0 : 1;
        if (aExact != bExact) return aExact.compareTo(bExact);
        return an.compareTo(bn);
      });
      _bookAccounts = accounts;
      if (_selectedAccountId == null && accounts.isNotEmpty) {
        _selectedAccountId = accounts.first['id']?.toString();
      }
    } catch (_) {
      // Fall back to calling the report without an account filter.
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      Map<String, dynamic>? params;
      if (_isCashOrBankBook) {
        await _ensureBookAccountsLoaded();
        final fyId = SessionStorage.financialYearId;
        params = {
          if (fyId != null && fyId.isNotEmpty) 'financial_year_id': fyId,
          if (_selectedAccountId != null && _selectedAccountId!.isNotEmpty)
            'account_id': _selectedAccountId,
        };
      } else if (widget.endpoint == '/reports/expense-summary' ||
          widget.endpoint == '/reports/sales-register' ||
          widget.endpoint == '/reports/sales-summary-invoice' ||
          widget.endpoint == '/reports/tcs-report' ||
          widget.endpoint == '/reports/tds-report' ||
          widget.endpoint == '/gst-reports/hsn-summary' ||
          widget.endpoint == '/gst-reports/gstr1' ||
          widget.endpoint == '/reports/godown-stock') {
        final fyId = SessionStorage.financialYearId;
        if (fyId != null && fyId.isNotEmpty) {
          params = {'financial_year_id': fyId};
        }
      }
      final res = await ErpServices.report(
        widget.endpoint,
        params: (params == null || params.isEmpty) ? null : params,
      );
      if (mounted) {
        setState(() {
          _data = res;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = apiErrorMessage(e);
          _loading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> _extractRows(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (raw is Map) {
      for (final k in ['rows', 'data', 'items', 'entries', 'b2b', 'invoices', 'accounts']) {
        if (raw[k] is List) {
          return (raw[k] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    }
    return const [];
  }

  String _pickText(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      final v = row[k];
      if (v != null) {
        final s = v.toString().trim();
        if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
      }
    }
    return '—';
  }

  double? _pickNumber(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      final v = row[k];
      if (v == null) continue;
      if (v is num) return v.toDouble();
      final s = v.toString().replaceAll(',', '').trim();
      if (s.isEmpty || s.toLowerCase() == 'null') continue;
      final parsed = double.tryParse(s);
      if (parsed != null) return parsed;
    }
    return null;
  }

  String _formatTbAmount(double? value) => _tbAmountFormat.format(value ?? 0);

  Widget _buildTrialBalanceRowCard(Map<String, dynamic> r) {
    final accountName = _pickText(
      r,
      const ['account_name', 'name', 'account', 'ledger_name', 'title'],
    );
    final group = _pickText(
      r,
      const [
        'group',
        'group_name',
        'account_group',
        'category',
        'type',
        'account_type',
        'parent_group',
      ],
    );
    final debit = _pickNumber(
      r,
      const ['debit', 'debit_total', 'total_debit', 'dr', 'closing_debit'],
    );
    final credit = _pickNumber(
      r,
      const ['credit', 'credit_total', 'total_credit', 'cr', 'closing_credit'],
    );
    final netBalance = _pickNumber(
          r,
          const ['net_balance', 'balance', 'closing_balance', 'net'],
        ) ??
        ((debit ?? 0) - (credit ?? 0));

    final netColor = netBalance < 0 ? AppColors.rose600 : AppColors.emerald600;

    final fields = <({String label, String value, Color? valueColor})>[
      (label: 'Account Name', value: accountName, valueColor: null),
      (label: 'Group', value: group, valueColor: null),
      (label: 'Debit', value: _formatTbAmount(debit), valueColor: null),
      (label: 'Credit', value: _formatTbAmount(credit), valueColor: null),
      (
        label: 'Net Balance',
        value: _formatTbAmount(netBalance),
        valueColor: netColor,
      ),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: fields
              .map(
                (f) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        f.label,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.ink500,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(
                          f.value,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: f.valueColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _extractRows(_data);
    final summaryMap = (_data is Map) ? Map<String, dynamic>.from(_data as Map) : null;
    final isTrialBalance = widget.endpoint == '/reports/trial-balance';
    final isProfitAndLoss = widget.endpoint == '/reports/profit-and-loss';
    final isBalanceSheet = widget.endpoint == '/reports/balance-sheet';
    final isJournalRegister = widget.endpoint == '/reports/journal-register';
    final isCashOrBankBook = _isCashOrBankBook;
    final isExpenseSummary = widget.endpoint == '/reports/expense-summary';
    final isSalesRegister = widget.endpoint == '/reports/sales-register';
    final isSalesSummaryInvoice =
        widget.endpoint == '/reports/sales-summary-invoice';
    final isTcsReport = widget.endpoint == '/reports/tcs-report';
    final isTdsReport = widget.endpoint == '/reports/tds-report';
    final isHsnSummary = widget.endpoint == '/gst-reports/hsn-summary';
    final isGstr1 = widget.endpoint == '/gst-reports/gstr1';
    final isGodownStock = widget.endpoint == '/reports/godown-stock';

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? EmptyStateView(
                  icon: Icons.error_outline,
                  title: 'Failed to load report',
                  subtitle: _error,
                  actionLabel: 'Retry',
                  onAction: _load,
                )
              : isProfitAndLoss
                  ? RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        children: [
                          _ProfitAndLossView(
                            rawData: _data,
                            amountFormat: _tbAmountFormat,
                          ),
                        ],
                      ),
                    )
                  : isBalanceSheet
                      ? RefreshIndicator(
                          onRefresh: _load,
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(16),
                            children: [
                              _BalanceSheetView(
                                rawData: _data,
                                amountFormat: _tbAmountFormat,
                              ),
                            ],
                          ),
                        )
                      : isJournalRegister
                          ? RefreshIndicator(
                              onRefresh: _load,
                              child: ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.all(16),
                                children: [
                                  _JournalRegisterView(
                                    rawData: _data,
                                    amountFormat: _tbAmountFormat,
                                  ),
                                ],
                              ),
                            )
                          : isCashOrBankBook
                              ? RefreshIndicator(
                                  onRefresh: _load,
                                  child: ListView(
                                    physics: const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.all(16),
                                    children: [
                                      if (_bookAccounts.isNotEmpty) ...[
                                        DropdownButtonFormField<String>(
                                          key: ValueKey(_selectedAccountId),
                                          initialValue: _selectedAccountId,
                                          isExpanded: true,
                                          decoration: InputDecoration(
                                            labelText: _isBankBook
                                                ? 'Bank Account'
                                                : 'Cash Account',
                                          ),
                                          items: _bookAccounts
                                              .map(
                                                (a) => DropdownMenuItem<String>(
                                                  value: a['id']?.toString(),
                                                  child: Text(
                                                    a['name']?.toString() ?? 'Account',
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              )
                                              .toList(),
                                          onChanged: (val) {
                                            if (val == null || val == _selectedAccountId) {
                                              return;
                                            }
                                            setState(() => _selectedAccountId = val);
                                            _load();
                                          },
                                        ),
                                        const SizedBox(height: 12),
                                      ],
                                      _CashBookView(
                                        rawData: _data,
                                        amountFormat: _tbAmountFormat,
                                      ),
                                    ],
                                  ),
                                )
                              : isExpenseSummary
                                  ? RefreshIndicator(
                                      onRefresh: _load,
                                      child: ListView(
                                        physics: const AlwaysScrollableScrollPhysics(),
                                        padding: const EdgeInsets.all(16),
                                        children: [
                                          _ExpenseSummaryView(
                                        rawData: _data,
                                        amountFormat: _tbAmountFormat,
                                      ),
                                    ],
                                  ),
                                )
                              : isSalesRegister
                                  ? RefreshIndicator(
                                      onRefresh: _load,
                                      child: ListView(
                                        physics: const AlwaysScrollableScrollPhysics(),
                                        padding: const EdgeInsets.all(16),
                                        children: [
                                          _SalesRegisterView(
                                            rawData: _data,
                                            amountFormat: _tbAmountFormat,
                                          ),
                                        ],
                                      ),
                                    )
                                  : isSalesSummaryInvoice
                                      ? RefreshIndicator(
                                          onRefresh: _load,
                                          child: ListView(
                                            physics:
                                                const AlwaysScrollableScrollPhysics(),
                                            padding: const EdgeInsets.all(16),
                                            children: [
                                              _SalesSummaryInvoiceView(
                                                rawData: _data,
                                                amountFormat: _tbAmountFormat,
                                              ),
                                            ],
                                          ),
                                        )
                                      : isTcsReport
                                          ? RefreshIndicator(
                                              onRefresh: _load,
                                              child: ListView(
                                                physics:
                                                    const AlwaysScrollableScrollPhysics(),
                                                padding: const EdgeInsets.all(16),
                                                children: [
                                                  _TcsReportView(
                                                    rawData: _data,
                                                    amountFormat: _tbAmountFormat,
                                                  ),
                                                ],
                                              ),
                                            )
                                          : isTdsReport
                                              ? RefreshIndicator(
                                                  onRefresh: _load,
                                                  child: ListView(
                                                    physics:
                                                        const AlwaysScrollableScrollPhysics(),
                                                    padding: const EdgeInsets.all(16),
                                                    children: [
                                                      _TdsReportView(
                                                        rawData: _data,
                                                        amountFormat: _tbAmountFormat,
                                                      ),
                                                    ],
                                                  ),
                                                )
                                              : isHsnSummary
                                                  ? RefreshIndicator(
                                                      onRefresh: _load,
                                                      child: ListView(
                                                        physics:
                                                            const AlwaysScrollableScrollPhysics(),
                                                        padding: const EdgeInsets.all(16),
                                                        children: [
                                                          _HsnSummaryView(
                                                            rawData: _data,
                                                            amountFormat: _tbAmountFormat,
                                                          ),
                                                        ],
                                                      ),
                                                    )
                                                  : isGstr1
                                                      ? RefreshIndicator(
                                                          onRefresh: _load,
                                                          child: ListView(
                                                            physics:
                                                                const AlwaysScrollableScrollPhysics(),
                                                            padding: const EdgeInsets.all(16),
                                                            children: [
                                                              _Gstr1View(
                                                                rawData: _data,
                                                                amountFormat: _tbAmountFormat,
                                                              ),
                                                            ],
                                                          ),
                                                        )
                                                      : isGodownStock
                                                          ? RefreshIndicator(
                                                              onRefresh: _load,
                                                              child: ListView(
                                                                physics:
                                                                    const AlwaysScrollableScrollPhysics(),
                                                                padding: const EdgeInsets.all(16),
                                                                children: [
                                                                  _GodownStockMatrixView(
                                                                    rawData: _data,
                                                                    amountFormat: _tbAmountFormat,
                                                                  ),
                                                                ],
                                                              ),
                                                            )
                                                          : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (summaryMap != null) ...[
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: summaryMap.entries
                                  .where((e) => e.value is num || e.value is String)
                                  .take(8)
                                  .map(
                                    (e) => Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 3),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(ErpFormat.titleize(e.key),
                                              style: const TextStyle(
                                                  color: AppColors.ink500,
                                                  fontSize: 13)),
                                          Text(
                                            e.value is num
                                                ? ErpFormat.number(e.value as num)
                                                : e.value.toString(),
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (rows.isEmpty)
                        const EmptyStateView(
                          icon: Icons.table_rows_outlined,
                          title: 'No rows for selected period',
                        )
                      else
                        for (final r in rows) ...[
                          if (isTrialBalance)
                            _buildTrialBalanceRowCard(r)
                          else
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: r.entries
                                      .where((e) =>
                                          e.value != null &&
                                          e.key != 'id' &&
                                          e.value is! Map &&
                                          e.value is! List)
                                      .take(6)
                                      .map(
                                        (e) => Padding(
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 2),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(ErpFormat.titleize(e.key),
                                                  style: const TextStyle(
                                                      fontSize: 12,
                                                      color: AppColors.ink500)),
                                              Flexible(
                                                child: Text(
                                                  e.value is num
                                                      ? ErpFormat.number(
                                                          e.value as num)
                                                      : e.value.toString(),
                                                  textAlign: TextAlign.right,
                                                  style: const TextStyle(
                                                      fontSize: 12.5,
                                                      fontWeight: FontWeight.w600),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            ),
                          const SizedBox(height: 8),
                        ],
                    ],
                  ),
                ),
    );
  }
}

class _PlLine {
  final String label;
  final double amount;
  final bool isHighlight;

  const _PlLine({
    required this.label,
    required this.amount,
    this.isHighlight = false,
  });
}

class _PlData {
  final List<_PlLine> debitLines;
  final List<_PlLine> creditLines;
  final double totalDebit;
  final double totalCredit;
  final double netProfit;
  final double? grossProfit;
  final double? closingStockValuation;

  const _PlData({
    required this.debitLines,
    required this.creditLines,
    required this.totalDebit,
    required this.totalCredit,
    required this.netProfit,
    this.grossProfit,
    this.closingStockValuation,
  });
}

class _ProfitAndLossView extends StatelessWidget {
  final dynamic rawData;
  final NumberFormat amountFormat;

  const _ProfitAndLossView({
    required this.rawData,
    required this.amountFormat,
  });

  static String _labelOf(Map<String, dynamic> row) {
    for (final k in const [
      'particulars',
      'account_name',
      'name',
      'account',
      'ledger_name',
      'title',
      'label',
    ]) {
      final v = row[k];
      if (v != null) {
        final s = v.toString().trim();
        if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
      }
    }
    return '—';
  }

  static double? _tryNumber(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    final s = v.toString().replaceAll(',', '').trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return null;
    return double.tryParse(s);
  }

  static double? _pickNumber(Map<String, dynamic> map, List<String> keys) {
    for (final k in keys) {
      if (map.containsKey(k)) {
        final parsed = _tryNumber(map[k]);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static List<Map<String, dynamic>> _asRowList(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static bool _isNetProfitLabel(String label) {
    final l = label.toLowerCase();
    return l.contains('net profit') || l.contains('net loss');
  }

  static bool _isTotalLabel(String label) {
    final l = label.toLowerCase().trim();
    return l == 'total' || l == 'total debit' || l == 'total credit';
  }

  static bool _isCreditSide(Map<String, dynamic> row) {
    for (final k in const ['side', 'type', 'account_type', 'category', 'section', 'group']) {
      final v = row[k]?.toString().toLowerCase().trim();
      if (v == null || v.isEmpty) continue;
      if (v == 'cr' ||
          v == 'credit' ||
          v.contains('income') ||
          v.contains('revenue') ||
          v.contains('sales')) {
        return true;
      }
      if (v == 'dr' ||
          v == 'debit' ||
          v.contains('expense') ||
          v.contains('cost') ||
          v.contains('purchase')) {
        return false;
      }
    }
    final label = _labelOf(row).toLowerCase();
    return label.contains('sales') || label.contains('income') || label.contains('revenue');
  }

  _PlData _parse(dynamic raw) {
    Map<String, dynamic> root = const {};
    List<Map<String, dynamic>> flatRows = const [];

    if (raw is Map) {
      root = Map<String, dynamic>.from(raw);
      if (root['data'] is Map) {
        root = Map<String, dynamic>.from(root['data'] as Map);
      } else if (root['data'] is List) {
        flatRows = _asRowList(root['data']);
      }
    } else if (raw is List) {
      flatRows = _asRowList(raw);
    }

    final debitLines = <_PlLine>[];
    final creditLines = <_PlLine>[];

    // Collect all Dr/expense lists (supports split direct/indirect/trading lists too).
    final explicitDrRows = <Map<String, dynamic>>[];
    const drListKeys = [
      'debit_rows',
      'debit_items',
      'debit_accounts',
      'debit',
      'dr',
      'expense_rows',
      'expense_items',
      'expense_accounts',
      'direct_expenses',
      'indirect_expenses',
      'trading_expenses',
      'operating_expenses',
      'expenses',
      'expense',
      'debits',
    ];
    for (final k in drListKeys) {
      if (root[k] is List) {
        explicitDrRows.addAll(_asRowList(root[k]));
      }
    }

    // Collect all Cr/income lists (supports split direct/indirect/trading lists too).
    final explicitCrRows = <Map<String, dynamic>>[];
    const crListKeys = [
      'credit_rows',
      'credit_items',
      'credit_accounts',
      'credit',
      'cr',
      'income_rows',
      'income_items',
      'income_accounts',
      'direct_income',
      'indirect_income',
      'trading_income',
      'other_income',
      'incomes',
      'income',
      'revenue',
      'credits',
    ];
    for (final k in crListKeys) {
      if (root[k] is List) {
        explicitCrRows.addAll(_asRowList(root[k]));
      }
    }

    final hasExplicitSideLists = explicitDrRows.isNotEmpty ||
        explicitCrRows.isNotEmpty ||
        drListKeys.any((k) => root[k] is List) ||
        crListKeys.any((k) => root[k] is List);

    if (hasExplicitSideLists) {
      for (final row in explicitDrRows) {
        final label = _labelOf(row);
        if (_isTotalLabel(label)) continue;
        final amt = _pickNumber(
              row,
              const ['amount', 'debit', 'dr', 'balance', 'net_balance', 'total', 'value'],
            ) ??
            0;
        debitLines.add(_PlLine(
          label: label,
          amount: amt,
          isHighlight: _isNetProfitLabel(label),
        ));
      }
      for (final row in explicitCrRows) {
        final label = _labelOf(row);
        if (_isTotalLabel(label)) continue;
        final amt = _pickNumber(
              row,
              const ['amount', 'credit', 'cr', 'balance', 'net_balance', 'total', 'value'],
            ) ??
            0;
        creditLines.add(_PlLine(label: label, amount: amt));
      }
    } else {
      // Case 2: Single list of rows.
      if (flatRows.isEmpty) {
        for (final k in const ['rows', 'items', 'entries', 'accounts']) {
          if (root[k] is List) {
            flatRows = _asRowList(root[k]);
            break;
          }
        }
      }

      if (flatRows.isNotEmpty) {
        for (final row in flatRows) {
          final label = _labelOf(row);
          if (_isTotalLabel(label)) continue;

          final dr = _pickNumber(row, const ['debit', 'dr', 'debit_total', 'total_debit']);
          final cr = _pickNumber(row, const ['credit', 'cr', 'credit_total', 'total_credit']);

          if (dr != null || cr != null) {
            final drVal = dr ?? 0;
            final crVal = cr ?? 0;
            if (drVal != 0 || (crVal == 0 && !_isCreditSide(row))) {
              debitLines.add(_PlLine(
                label: label,
                amount: drVal,
                isHighlight: _isNetProfitLabel(label),
              ));
            }
            if (crVal != 0 || (drVal == 0 && _isCreditSide(row))) {
              creditLines.add(_PlLine(label: label, amount: crVal));
            }
          } else {
            final amt = _pickNumber(
                  row,
                  const ['amount', 'balance', 'net_balance', 'total', 'value'],
                ) ??
                0;
            if (_isCreditSide(row)) {
              creditLines.add(_PlLine(label: label, amount: amt));
            } else {
              debitLines.add(_PlLine(
                label: label,
                amount: amt,
                isHighlight: _isNetProfitLabel(label),
              ));
            }
          }
        }
      } else {
        // Case 3: Flat numeric fields on the root map.
        const ignoredKeys = {
          'net_profit',
          'netprofit',
          'net_income',
          'gross_profit',
          'grossprofit',
          'closing_stock',
          'closingstock',
          'closing_stock_valuation',
          'closingstockvaluation',
          'total_debit',
          'debit_total',
          'total_credit',
          'credit_total',
          'total_expenses',
          'total_income',
          'total_revenue',
          'total_dr',
          'total_cr',
        };
        for (final entry in root.entries) {
          final keyLower = entry.key.toLowerCase();
          if (ignoredKeys.contains(keyLower)) continue;
          final amt = _tryNumber(entry.value);
          if (amt == null) continue;
          final label = ErpFormat.titleize(entry.key);
          if (keyLower.contains('sales') ||
              keyLower.contains('income') ||
              keyLower.contains('revenue')) {
            creditLines.add(_PlLine(label: label, amount: amt));
          } else {
            debitLines.add(_PlLine(
              label: label,
              amount: amt,
              isHighlight: _isNetProfitLabel(label),
            ));
          }
        }
      }
    }

    final drSumWithoutProfit = debitLines
        .where((l) => !_isNetProfitLabel(l.label))
        .fold<double>(0, (acc, l) => acc + l.amount);
    final crSum = creditLines.fold<double>(0, (acc, l) => acc + l.amount);

    final netProfitFromRow = debitLines
        .where((l) => _isNetProfitLabel(l.label))
        .map((l) => l.amount)
        .cast<double?>()
        .firstWhere((v) => v != null, orElse: () => null);

    final summary = root['summary'] is Map
        ? Map<String, dynamic>.from(root['summary'] as Map)
        : const <String, dynamic>{};

    double? pickRootOrSummary(List<String> keys) =>
        _pickNumber(root, keys) ?? _pickNumber(summary, keys);

    final netProfit = pickRootOrSummary(
          const ['net_profit', 'netProfit', 'net_income', 'profit'],
        ) ??
        netProfitFromRow ??
        (crSum - drSumWithoutProfit);

    // Ensure "Net Profit transferred to Capital" appears on the Dr side.
    final hasNetProfitOnDr = debitLines.any((l) => _isNetProfitLabel(l.label));
    if (!hasNetProfitOnDr && (debitLines.isNotEmpty || creditLines.isNotEmpty || netProfit != 0)) {
      debitLines.add(_PlLine(
        label: 'Net Profit transferred to Capital',
        amount: netProfit,
        isHighlight: true,
      ));
    }

    final drSum = debitLines.fold<double>(0, (acc, l) => acc + l.amount);

    final totalDebit = pickRootOrSummary(
          const ['total_debit', 'debit_total', 'total_dr'],
        ) ??
        drSum;

    final totalCredit = pickRootOrSummary(
          const ['total_credit', 'credit_total', 'total_cr', 'total_income', 'total_revenue'],
        ) ??
        crSum;

    final grossProfit = pickRootOrSummary(
      const [
        'gross_profit',
        'grossProfit',
        'gross_profit_loss',
        'gross_margin',
      ],
    );

    final closingStockValuation = pickRootOrSummary(
      const [
        'closing_stock_valuation',
        'closingStockValuation',
        'closing_stock_value',
        'closingStockValue',
        'closing_stock_amount',
        'closing_inventory_valuation',
        'closing_inventory_value',
        'closing_inventory',
        'closing_stock',
        'closingStock',
        'stock_valuation',
        'stock_value',
      ],
    );

    return _PlData(
      debitLines: debitLines,
      creditLines: creditLines,
      totalDebit: totalDebit,
      totalCredit: totalCredit,
      netProfit: netProfit,
      grossProfit: grossProfit,
      closingStockValuation: closingStockValuation,
    );
  }

  Widget _buildHeader(double netProfit) {
    final isNegative = netProfit < 0;
    final valueColor = isNegative ? AppColors.rose600 : AppColors.emerald600;
    final bgColor = isNegative ? AppColors.rose50 : AppColors.emerald50;
    final borderColor = isNegative ? AppColors.rose200 : AppColors.emerald200;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Net Profit',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: valueColor.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              ErpFormat.currency(netProfit),
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: valueColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatInr(double value) {
    final absFormatted = amountFormat.format(value.abs());
    return value < 0 ? '-₹$absFormatted' : '₹$absFormatted';
  }

  Widget _buildSideTable({
    required String headerLabel,
    required String totalLabel,
    required List<_PlLine> lines,
    required double totalAmount,
  }) {
    final regularLines = lines.where((l) => !l.isHighlight).toList();
    final highlightLines = lines.where((l) => l.isHighlight).toList();

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.borderStrong, width: 1),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    headerLabel.toUpperCase(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                      color: AppColors.ink500,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'AMOUNT',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                    color: AppColors.ink500,
                  ),
                ),
              ],
            ),
          ),
          if (lines.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              child: Text(
                'No entries',
                style: TextStyle(fontSize: 13, color: AppColors.ink400),
              ),
            )
          else ...[
            for (final line in regularLines)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        line.label,
                        softWrap: true,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w400,
                          color: AppColors.ink900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _formatInr(line.amount),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            if (highlightLines.isNotEmpty)
              for (final line in highlightLines)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: AppColors.border, width: 1),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          line.label,
                          softWrap: true,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: line.amount < 0
                                ? AppColors.rose600
                                : AppColors.emerald600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _formatInr(line.amount),
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: line.amount < 0
                              ? AppColors.rose600
                              : AppColors.emerald600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: AppColors.borderStrong, width: 1.2),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    totalLabel,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink900,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  _formatInr(totalAmount),
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink900,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _parse(rawData);

    final footerParts = <String>[
      if (data.grossProfit != null)
        'Gross Profit: ${_formatInr(data.grossProfit!)}',
      if (data.closingStockValuation != null)
        'Closing Stock Valuation: ${_formatInr(data.closingStockValuation!)}',
    ];
    final footerText = footerParts.isEmpty ? null : footerParts.join(' · ');

    final debitTable = _buildSideTable(
      headerLabel: 'Particulars (Dr / Expenses)',
      totalLabel: 'Total Debit',
      lines: data.debitLines,
      totalAmount: data.totalDebit,
    );

    final creditTable = _buildSideTable(
      headerLabel: 'Particulars (Cr / Income)',
      totalLabel: 'Total Credit',
      lines: data.creditLines,
      totalAmount: data.totalCredit,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(data.netProfit),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 680) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: debitTable),
                  const SizedBox(width: 16),
                  Expanded(child: creditTable),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                debitTable,
                const SizedBox(height: 16),
                creditTable,
              ],
            );
          },
        ),
        if (footerText != null) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border, width: 1),
            ),
            child: Text(
              footerText,
              softWrap: true,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppColors.ink500,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _BsLine {
  final String name;
  final String? group;
  final double amount;
  final bool isBold;

  const _BsLine({
    required this.name,
    this.group,
    required this.amount,
    this.isBold = false,
  });
}

class _BsData {
  final List<_BsLine> liabilitiesAndEquity;
  final List<_BsLine> assets;
  final double totalLiabilitiesAndEquity;
  final double totalAssets;

  const _BsData({
    required this.liabilitiesAndEquity,
    required this.assets,
    required this.totalLiabilitiesAndEquity,
    required this.totalAssets,
  });
}

class _BalanceSheetView extends StatelessWidget {
  final dynamic rawData;
  final NumberFormat amountFormat;

  const _BalanceSheetView({
    required this.rawData,
    required this.amountFormat,
  });

  static String _labelOf(Map<String, dynamic> row) {
    for (final k in const [
      'account_name',
      'name',
      'particulars',
      'ledger_name',
      'account',
      'title',
      'label',
    ]) {
      final v = row[k];
      if (v != null) {
        final s = v.toString().trim();
        if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
      }
    }
    return '—';
  }

  static String? _groupOf(Map<String, dynamic> row) {
    for (final k in const [
      'group_name',
      'group',
      'account_group',
      'sub_group',
      'parent_group',
      'category',
    ]) {
      final v = row[k];
      if (v != null) {
        final s = v.toString().trim();
        if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
      }
    }
    return null;
  }

  static double? _tryNumber(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    final s = v.toString().replaceAll(',', '').trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return null;
    return double.tryParse(s);
  }

  static double? _pickNumber(Map<String, dynamic> map, List<String> keys) {
    for (final k in keys) {
      if (map.containsKey(k)) {
        final parsed = _tryNumber(map[k]);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static List<Map<String, dynamic>> _asRowList(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static bool _isTotalLabel(String label) {
    final l = label.toLowerCase().trim();
    return l.startsWith('total ');
  }

  static bool _isNetProfitLabel(String label) {
    final l = label.toLowerCase();
    return l.contains('net profit') || l.contains('net loss');
  }

  static bool _isAssetRow(Map<String, dynamic> row) {
    for (final k in const [
      'side',
      'type',
      'account_type',
      'section',
      'category',
      'group',
      'group_name',
    ]) {
      final v = row[k]?.toString().toLowerCase().trim();
      if (v == null || v.isEmpty) continue;
      if (v.contains('asset') ||
          v.contains('debtor') ||
          v.contains('bank') ||
          v.contains('cash') ||
          v.contains('inventory')) {
        return true;
      }
      if (v.contains('liabilit') ||
          v.contains('equity') ||
          v.contains('capital') ||
          v.contains('creditor') ||
          v.contains('duties') ||
          v.contains('tax') ||
          v.contains('reserve') ||
          v.contains('surplus')) {
        return false;
      }
    }
    return false;
  }

  _BsLine _toLine(Map<String, dynamic> row) {
    final name = _labelOf(row);
    final group = _groupOf(row);
    final amt = _pickNumber(
          row,
          const ['amount', 'balance', 'closing_balance', 'net_balance', 'total', 'value'],
        ) ??
        0;
    return _BsLine(
      name: name,
      group: group,
      amount: amt,
      isBold: _isNetProfitLabel(name),
    );
  }

  _BsData _parse(dynamic raw) {
    Map<String, dynamic> root = const {};
    List<Map<String, dynamic>> flatRows = const [];

    if (raw is Map) {
      root = Map<String, dynamic>.from(raw);
      if (root['data'] is Map) {
        root = Map<String, dynamic>.from(root['data'] as Map);
      } else if (root['data'] is List) {
        flatRows = _asRowList(root['data']);
      }
    } else if (raw is List) {
      flatRows = _asRowList(raw);
    }

    final liabEq = <_BsLine>[];
    final assets = <_BsLine>[];

    const liabKeys = [
      'liabilities_and_equity',
      'liability_and_equity',
      'liabilities_equity',
      'liabilities',
      'liability_rows',
      'liability_items',
      'equity',
      'equity_rows',
      'equity_items',
      'capital',
    ];
    const assetKeys = [
      'assets',
      'asset_rows',
      'asset_items',
      'current_assets',
      'fixed_assets',
    ];

    final hasExplicitLists =
        liabKeys.any((k) => root[k] is List) || assetKeys.any((k) => root[k] is List);

    if (hasExplicitLists) {
      for (final k in liabKeys) {
        if (root[k] is List) {
          for (final row in _asRowList(root[k])) {
            final name = _labelOf(row);
            if (_isTotalLabel(name)) continue;
            liabEq.add(_toLine(row));
          }
        }
      }
      for (final k in assetKeys) {
        if (root[k] is List) {
          for (final row in _asRowList(root[k])) {
            final name = _labelOf(row);
            if (_isTotalLabel(name)) continue;
            assets.add(_toLine(row));
          }
        }
      }
    } else {
      if (flatRows.isEmpty) {
        for (final k in const ['rows', 'items', 'entries', 'accounts']) {
          if (root[k] is List) {
            flatRows = _asRowList(root[k]);
            break;
          }
        }
      }
      for (final row in flatRows) {
        final name = _labelOf(row);
        if (_isTotalLabel(name)) continue;
        if (_isAssetRow(row)) {
          assets.add(_toLine(row));
        } else {
          liabEq.add(_toLine(row));
        }
      }
    }

    final summary = root['summary'] is Map
        ? Map<String, dynamic>.from(root['summary'] as Map)
        : const <String, dynamic>{};

    double? pickRootOrSummary(List<String> keys) =>
        _pickNumber(root, keys) ?? _pickNumber(summary, keys);

    // Append Current Period Net Profit if provided at root/summary but missing from rows.
    final hasNetProfitRow = liabEq.any((l) => _isNetProfitLabel(l.name));
    final netProfit = pickRootOrSummary(const [
      'current_period_net_profit',
      'net_profit',
      'netProfit',
    ]);
    if (!hasNetProfitRow && netProfit != null && netProfit != 0) {
      liabEq.add(_BsLine(
        name: netProfit < 0 ? 'Current Period Net Loss' : 'Current Period Net Profit',
        group: 'Reserves & Surplus',
        amount: netProfit,
        isBold: true,
      ));
    }

    final liabSum = liabEq.fold<double>(0, (acc, l) => acc + l.amount);
    final assetSum = assets.fold<double>(0, (acc, l) => acc + l.amount);

    final totalLiabEq = pickRootOrSummary(const [
          'total_liabilities_and_equity',
          'total_liabilities_equity',
          'total_liability_equity',
          'total_liabilities',
        ]) ??
        liabSum;

    final totalAssets = pickRootOrSummary(const [
          'total_assets',
          'assets_total',
        ]) ??
        assetSum;

    return _BsData(
      liabilitiesAndEquity: liabEq,
      assets: assets,
      totalLiabilitiesAndEquity: totalLiabEq,
      totalAssets: totalAssets,
    );
  }

  String _formatInr(double value) {
    final absFormatted = amountFormat.format(value.abs());
    return value < 0 ? '-₹$absFormatted' : '₹$absFormatted';
  }

  Widget _buildSideTable({
    required String headerLabel,
    required String totalLabel,
    required List<_BsLine> lines,
    required double totalAmount,
  }) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.borderStrong, width: 1),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    headerLabel.toUpperCase(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                      color: AppColors.ink500,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'AMOUNT',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                    color: AppColors.ink500,
                  ),
                ),
              ],
            ),
          ),
          if (lines.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              child: Text(
                'No entries',
                style: TextStyle(fontSize: 13, color: AppColors.ink400),
              ),
            )
          else
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9.5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: line.name,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight:
                                    line.isBold ? FontWeight.w700 : FontWeight.w400,
                                color: AppColors.ink900,
                              ),
                            ),
                            if (line.group != null && line.group!.isNotEmpty)
                              TextSpan(
                                text: ' (${line.group})',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                  color: AppColors.ink500,
                                ),
                              ),
                          ],
                        ),
                        softWrap: true,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _formatInr(line.amount),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: line.isBold ? FontWeight.w600 : FontWeight.w500,
                        color: AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: AppColors.borderStrong, width: 1.2),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    totalLabel,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink900,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  _formatInr(totalAmount),
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink900,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _parse(rawData);

    final liabilitiesTable = _buildSideTable(
      headerLabel: 'Liabilities & Equity',
      totalLabel: 'Total Liabilities & Equity',
      lines: data.liabilitiesAndEquity,
      totalAmount: data.totalLiabilitiesAndEquity,
    );

    final assetsTable = _buildSideTable(
      headerLabel: 'Assets',
      totalLabel: 'Total Assets',
      lines: data.assets,
      totalAmount: data.totalAssets,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 680) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: liabilitiesTable),
              const SizedBox(width: 16),
              Expanded(child: assetsTable),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            liabilitiesTable,
            const SizedBox(height: 16),
            assetsTable,
          ],
        );
      },
    );
  }
}

class _JrRow {
  final String date;
  final String voucherNo;
  final String source;
  final String accountsImpacted;
  final String narration;
  final double debit;
  final double credit;
  final String status;

  const _JrRow({
    required this.date,
    required this.voucherNo,
    required this.source,
    required this.accountsImpacted,
    required this.narration,
    required this.debit,
    required this.credit,
    required this.status,
  });
}

class _JournalRegisterView extends StatelessWidget {
  final dynamic rawData;
  final NumberFormat amountFormat;

  const _JournalRegisterView({
    required this.rawData,
    required this.amountFormat,
  });

  static String _pickText(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      final v = row[k];
      if (v != null) {
        final s = v.toString().trim();
        if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
      }
    }
    return '';
  }

  static double? _tryNumber(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    final s = v.toString().replaceAll(',', '').trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return null;
    return double.tryParse(s);
  }

  static double? _pickNumber(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      if (row.containsKey(k)) {
        final parsed = _tryNumber(row[k]);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static List<Map<String, dynamic>> _extractRows(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      for (final k in const ['rows', 'data', 'items', 'entries', 'journals', 'vouchers']) {
        final v = map[k];
        if (v is List) {
          return v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        }
        if (v is Map) {
          final nested = _extractRows(v);
          if (nested.isNotEmpty) return nested;
        }
      }
    }
    return const [];
  }

  static String _accountNameFromDynamic(dynamic item) {
    if (item == null) return '';
    if (item is String) {
      final s = item.trim();
      return (s.isNotEmpty && s.toLowerCase() != 'null') ? s : '';
    }
    if (item is Map) {
      final m = Map<String, dynamic>.from(item);
      for (final k in const [
        'account_name',
        'ledger_name',
        'name',
        'title',
        'label',
        'account_title',
      ]) {
        final v = m[k];
        if (v is String && v.trim().isNotEmpty && v.trim().toLowerCase() != 'null') {
          return v.trim();
        }
      }
      for (final k in const ['account', 'ledger', 'coa']) {
        final v = m[k];
        final nested = _accountNameFromDynamic(v);
        if (nested.isNotEmpty) return nested;
      }
    }
    return '';
  }

  static String _extractAccounts(Map<String, dynamic> row) {
    for (final k in const [
      'accounts_impacted',
      'impacted_accounts',
      'accounts_summary',
      'account_summary',
      'accounts',
      'account_names',
      'account_list',
      'ledgers_impacted',
      'ledgers',
      'ledger_names',
      'account_name',
      'ledger_name',
      'particulars',
    ]) {
      final v = row[k];
      if (v is String && v.trim().isNotEmpty && v.trim().toLowerCase() != 'null') {
        return v.trim();
      }
      if (v is List) {
        final names = <String>[];
        for (final item in v) {
          final n = _accountNameFromDynamic(item);
          if (n.isNotEmpty && !names.contains(n)) names.add(n);
        }
        if (names.isNotEmpty) return names.join(' / ');
      }
      if (v is Map) {
        final n = _accountNameFromDynamic(v);
        if (n.isNotEmpty) return n;
      }
    }

    // Check debit/credit pair fields if provided directly on the row.
    final pairNames = <String>[];
    for (final k in const [
      'debit_account',
      'dr_account',
      'debit_ledger',
      'from_account',
      'credit_account',
      'cr_account',
      'credit_ledger',
      'to_account',
    ]) {
      final n = _accountNameFromDynamic(row[k]);
      if (n.isNotEmpty && !pairNames.contains(n)) pairNames.add(n);
    }
    if (pairNames.isNotEmpty) return pairNames.join(' / ');

    for (final k in const [
      'lines',
      'entries',
      'journal_lines',
      'journal_entry_lines',
      'voucher_lines',
      'ledger_entries',
      'postings',
      'items',
    ]) {
      final v = row[k];
      if (v is List) {
        final names = <String>[];
        for (final item in v) {
          final n = _accountNameFromDynamic(item);
          if (n.isNotEmpty && !names.contains(n)) names.add(n);
        }
        if (names.isNotEmpty) return names.join(' / ');
      }
    }

    return '—';
  }

  List<_JrRow> _parse(dynamic raw) {
    final rows = _extractRows(raw);
    return rows.map((row) {
      final rawDate = _pickText(
        row,
        const ['date', 'entry_date', 'voucher_date', 'txn_date', 'transaction_date', 'posting_date'],
      );
      final date = rawDate.isEmpty ? '—' : ErpFormat.date(rawDate);

      final voucherNo = _pickText(
        row,
        const ['voucher_no', 'voucher_number', 'entry_no', 'ref_no', 'reference_no', 'number'],
      );

      final rawSource = _pickText(
        row,
        const ['source', 'source_type', 'voucher_type', 'module', 'type'],
      );
      final source = rawSource.isEmpty ? '—' : ErpFormat.titleize(rawSource);

      final accounts = _extractAccounts(row);

      final narration = _pickText(
        row,
        const ['narration', 'description', 'remarks', 'memo', 'note'],
      );

      double debit = _pickNumber(
            row,
            const ['debit', 'total_debit', 'debit_total', 'dr', 'dr_amount'],
          ) ??
          0;
      double credit = _pickNumber(
            row,
            const ['credit', 'total_credit', 'credit_total', 'cr', 'cr_amount'],
          ) ??
          0;

      if (debit == 0 && credit == 0) {
        for (final k in const ['lines', 'entries', 'journal_lines', 'items']) {
          final v = row[k];
          if (v is List) {
            for (final item in v.whereType<Map>()) {
              final line = Map<String, dynamic>.from(item);
              debit += _pickNumber(line, const ['debit', 'dr', 'dr_amount']) ?? 0;
              credit += _pickNumber(line, const ['credit', 'cr', 'cr_amount']) ?? 0;
            }
            break;
          }
        }
      }

      final status = _pickText(row, const ['status', 'state']);

      return _JrRow(
        date: date,
        voucherNo: voucherNo,
        source: source,
        accountsImpacted: accounts,
        narration: narration,
        debit: debit,
        credit: credit,
        status: status.isEmpty ? '—' : status,
      );
    }).toList();
  }

  String _formatInr(double value) {
    final absFormatted = amountFormat.format(value.abs());
    return value < 0 ? '-₹$absFormatted' : '₹$absFormatted';
  }

  Widget _buildHeaderCell(String label, {TextAlign align = TextAlign.left}) {
    return Text(
      label,
      textAlign: align,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
        color: AppColors.ink500,
      ),
    );
  }

  Widget _buildWideTable(List<_JrRow> rows) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.borderStrong, width: 1),
              ),
            ),
            child: Row(
              children: [
                SizedBox(width: 96, child: _buildHeaderCell('DATE')),
                const SizedBox(width: 10),
                SizedBox(width: 84, child: _buildHeaderCell('VOUCHER #')),
                const SizedBox(width: 10),
                SizedBox(width: 84, child: _buildHeaderCell('SOURCE')),
                const SizedBox(width: 12),
                Expanded(flex: 3, child: _buildHeaderCell('ACCOUNTS IMPACTED')),
                const SizedBox(width: 12),
                Expanded(flex: 3, child: _buildHeaderCell('NARRATION')),
                const SizedBox(width: 12),
                SizedBox(width: 98, child: _buildHeaderCell('DEBIT', align: TextAlign.right)),
                const SizedBox(width: 12),
                SizedBox(width: 98, child: _buildHeaderCell('CREDIT', align: TextAlign.right)),
                const SizedBox(width: 12),
                SizedBox(width: 82, child: _buildHeaderCell('STATUS', align: TextAlign.center)),
              ],
            ),
          ),
          for (final r in rows)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.border, width: 0.8),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 96,
                    child: Text(
                      r.date,
                      style: const TextStyle(fontSize: 13, color: AppColors.ink900),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 84,
                    child: Text(
                      r.voucherNo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: AppColors.ink700),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 84,
                    child: Text(
                      r.source,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: Text(
                      r.accountsImpacted,
                      softWrap: true,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: AppColors.ink900),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: Text(
                      r.narration,
                      softWrap: true,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.ink500),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 98,
                    child: Text(
                      _formatInr(r.debit),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 98,
                    child: Text(
                      _formatInr(r.credit),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 82,
                    child: Center(
                      child: r.status == '—'
                          ? const Text('—', style: TextStyle(color: AppColors.ink400))
                          : StatusBadge(status: r.status),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCardList(List<_JrRow> rows) {
    return Column(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          rows[i].voucherNo.isEmpty
                              ? rows[i].date
                              : '${rows[i].date} · ${rows[i].voucherNo}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (rows[i].status != '—') StatusBadge(status: rows[i].status),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    rows[i].source,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'ACCOUNTS IMPACTED',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink400,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    rows[i].accountsImpacted,
                    softWrap: true,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink900,
                    ),
                  ),
                  if (rows[i].narration.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      rows[i].narration,
                      softWrap: true,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.ink500,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.only(top: 9),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: AppColors.border, width: 0.8),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'DEBIT',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink400,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _formatInr(rows[i].debit),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink900,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text(
                                'CREDIT',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink400,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _formatInr(rows[i].credit),
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink900,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _parse(rawData);
    if (rows.isEmpty) {
      return const EmptyStateView(
        icon: Icons.table_rows_outlined,
        title: 'No rows for selected period',
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 780) {
          return _buildWideTable(rows);
        }
        return _buildCardList(rows);
      },
    );
  }
}

class _CbRow {
  final String date;
  final String docNo;
  final String type;
  final String narration;
  final double debit;
  final double credit;
  final double balance;
  final String balanceSide;

  const _CbRow({
    required this.date,
    required this.docNo,
    required this.type,
    required this.narration,
    required this.debit,
    required this.credit,
    required this.balance,
    required this.balanceSide,
  });
}

class _CashBookView extends StatelessWidget {
  final dynamic rawData;
  final NumberFormat amountFormat;

  const _CashBookView({
    required this.rawData,
    required this.amountFormat,
  });

  static String _pickText(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      final v = row[k];
      if (v != null) {
        final s = v.toString().trim();
        if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
      }
    }
    return '';
  }

  static double? _tryNumber(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    final s = v.toString().replaceAll(',', '').trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return null;
    return double.tryParse(s);
  }

  static double? _pickNumber(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      if (row.containsKey(k)) {
        final parsed = _tryNumber(row[k]);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static List<Map<String, dynamic>> _extractRows(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      for (final k in const [
        'rows',
        'data',
        'items',
        'entries',
        'transactions',
        'ledger',
        'ledger_lines',
        'cash_book',
        'book',
        'statement',
        'movements',
        'lines',
        'records',
        'vouchers',
        'results',
      ]) {
        final v = map[k];
        if (v is List) {
          final rows =
              v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          if (rows.isNotEmpty) return rows;
        }
        if (v is Map) {
          final nested = _extractRows(v);
          if (nested.isNotEmpty) return nested;
        }
      }
      // Fallback: pick the first non-empty list of maps in the payload.
      for (final v in map.values) {
        if (v is List) {
          final rows =
              v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          if (rows.isNotEmpty) return rows;
        }
      }
    }
    return const [];
  }

  static ({double value, String side})? _parseBalanceValue(dynamic raw) {
    if (raw == null) return null;
    if (raw is num) {
      final v = raw.toDouble();
      return (value: v, side: v == 0 ? '' : (v < 0 ? 'Cr' : 'Dr'));
    }
    final s = raw.toString().replaceAll(',', '').replaceAll('₹', '').trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return null;
    final lower = s.toLowerCase();
    String side = '';
    String numPart = s;
    if (lower.endsWith(' dr')) {
      side = 'Dr';
      numPart = s.substring(0, s.length - 3).trim();
    } else if (lower.endsWith(' cr')) {
      side = 'Cr';
      numPart = s.substring(0, s.length - 3).trim();
    }
    final parsed = double.tryParse(numPart);
    if (parsed == null) return null;
    if (side.isEmpty && parsed != 0) {
      side = parsed < 0 ? 'Cr' : 'Dr';
    }
    return (value: parsed, side: side);
  }

  static double _openingBalance(dynamic raw) {
    if (raw is! Map) return 0;
    final map = Map<String, dynamic>.from(raw);
    final root = map['data'] is Map ? Map<String, dynamic>.from(map['data'] as Map) : map;
    return _pickNumber(
          root,
          const ['opening_balance', 'openingBalance', 'opening'],
        ) ??
        0;
  }

  List<_CbRow> _parse(dynamic raw) {
    final rows = _extractRows(raw);
    double running = _openingBalance(raw);

    return rows.map((row) {
      final rawDate = _pickText(
        row,
        const [
          'date',
          'entry_date',
          'voucher_date',
          'doc_date',
          'txn_date',
          'transaction_date',
          'posting_date',
        ],
      );
      final date = rawDate.isEmpty ? '—' : ErpFormat.date(rawDate);

      final docNo = _pickText(
        row,
        const [
          'doc_no',
          'doc_number',
          'document_no',
          'source_no',
          'voucher_no',
          'voucher_number',
          'voucher',
          'entry_no',
          'ref_no',
          'reference_no',
          'reference',
          'invoice_no',
          'number',
        ],
      );

      final rawType = _pickText(
        row,
        const [
          'type',
          'doc_type',
          'entry_type',
          'voucher_type',
          'source_type',
          'source',
          'txn_type',
          'transaction_type',
          'module',
        ],
      );
      final type = rawType.isEmpty ? '—' : ErpFormat.titleize(rawType);

      final narration = _pickText(
        row,
        const [
          'narration',
          'description',
          'remarks',
          'memo',
          'particulars',
          'note',
          'account_name',
        ],
      );

      final debit = _pickNumber(
            row,
            const ['debit', 'dr', 'dr_amount', 'debit_amount', 'inward', 'receipt', 'received'],
          ) ??
          0;
      final credit = _pickNumber(
            row,
            const ['credit', 'cr', 'cr_amount', 'credit_amount', 'outward', 'payment', 'paid'],
          ) ??
          0;

      ({double value, String side})? parsedBalance;
      for (final k in const ['balance', 'running_balance', 'closing_balance', 'net_balance']) {
        if (row.containsKey(k)) {
          parsedBalance = _parseBalanceValue(row[k]);
          if (parsedBalance != null) break;
        }
      }

      if (parsedBalance != null) {
        running = parsedBalance.value;
      } else {
        running = running + debit - credit;
      }

      final explicitSide = _pickText(
        row,
        const ['balance_type', 'balance_side', 'dr_cr', 'drcr', 'side'],
      ).toLowerCase();
      final String balanceSide;
      if (explicitSide == 'dr' || explicitSide == 'debit') {
        balanceSide = 'Dr';
      } else if (explicitSide == 'cr' || explicitSide == 'credit') {
        balanceSide = 'Cr';
      } else if (parsedBalance != null && parsedBalance.side.isNotEmpty) {
        balanceSide = parsedBalance.side;
      } else if (running == 0) {
        balanceSide = '';
      } else {
        balanceSide = running < 0 ? 'Cr' : 'Dr';
      }

      return _CbRow(
        date: date,
        docNo: docNo,
        type: type,
        narration: narration,
        debit: debit,
        credit: credit,
        balance: running,
        balanceSide: balanceSide,
      );
    }).toList();
  }

  String _formatInr(double value) {
    final absFormatted = amountFormat.format(value.abs());
    return value < 0 ? '-₹$absFormatted' : '₹$absFormatted';
  }

  String _formatDrCr(double value) => value == 0 ? '—' : _formatInr(value);

  String _formatBalance(_CbRow r) {
    final absFormatted = '₹${amountFormat.format(r.balance.abs())}';
    return r.balanceSide.isEmpty ? absFormatted : '$absFormatted ${r.balanceSide}';
  }

  Widget _buildHeaderCell(String label, {TextAlign align = TextAlign.left}) {
    return Text(
      label,
      textAlign: align,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
        color: AppColors.ink500,
      ),
    );
  }

  Widget _buildWideTable(List<_CbRow> rows) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.borderStrong, width: 1),
              ),
            ),
            child: Row(
              children: [
                SizedBox(width: 96, child: _buildHeaderCell('DATE')),
                const SizedBox(width: 10),
                SizedBox(width: 92, child: _buildHeaderCell('DOC #')),
                const SizedBox(width: 10),
                SizedBox(width: 90, child: _buildHeaderCell('TYPE')),
                const SizedBox(width: 12),
                Expanded(child: _buildHeaderCell('NARRATION')),
                const SizedBox(width: 12),
                SizedBox(width: 100, child: _buildHeaderCell('DEBIT', align: TextAlign.right)),
                const SizedBox(width: 12),
                SizedBox(width: 100, child: _buildHeaderCell('CREDIT', align: TextAlign.right)),
                const SizedBox(width: 12),
                SizedBox(width: 110, child: _buildHeaderCell('BALANCE', align: TextAlign.right)),
              ],
            ),
          ),
          for (final r in rows)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.border, width: 0.8),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 96,
                    child: Text(
                      r.date,
                      style: const TextStyle(fontSize: 13, color: AppColors.ink900),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 92,
                    child: Text(
                      r.docNo.isEmpty ? '—' : r.docNo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: r.docNo.isEmpty ? FontWeight.w400 : FontWeight.w700,
                        fontFamily: r.docNo.isEmpty ? null : 'monospace',
                        color: r.docNo.isEmpty ? AppColors.ink400 : AppColors.ink900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 90,
                    child: Text(
                      r.type,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      r.narration.isEmpty ? '—' : r.narration,
                      softWrap: true,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.ink500),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 100,
                    child: Text(
                      _formatDrCr(r.debit),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: r.debit == 0 ? AppColors.ink400 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 100,
                    child: Text(
                      _formatDrCr(r.credit),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: r.credit == 0 ? AppColors.ink400 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 110,
                    child: Text(
                      _formatBalance(r),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCardList(List<_CbRow> rows) {
    return Column(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: rows[i].date,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink500,
                                ),
                              ),
                              if (rows[i].docNo.isNotEmpty) ...[
                                const TextSpan(
                                  text: '  ·  ',
                                  style: TextStyle(color: AppColors.ink400),
                                ),
                                TextSpan(
                                  text: rows[i].docNo,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'monospace',
                                    color: AppColors.ink900,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          rows[i].type,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (rows[i].narration.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'NARRATION',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink400,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      rows[i].narration,
                      softWrap: true,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.ink900,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.only(top: 9),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: AppColors.border, width: 0.8),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'DEBIT',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink400,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _formatDrCr(rows[i].debit),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: rows[i].debit == 0
                                      ? AppColors.ink400
                                      : AppColors.ink900,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const Text(
                                'CREDIT',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink400,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _formatDrCr(rows[i].credit),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: rows[i].credit == 0
                                      ? AppColors.ink400
                                      : AppColors.ink900,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text(
                                'BALANCE',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink400,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _formatBalance(rows[i]),
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink900,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _parse(rawData);
    if (rows.isEmpty) {
      return const EmptyStateView(
        icon: Icons.table_rows_outlined,
        title: 'No rows for selected period',
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 780) {
          return _buildWideTable(rows);
        }
        return _buildCardList(rows);
      },
    );
  }
}

class _EsRow {
  final String expenseLedger;
  final String group;
  final String type;
  final int vouchers;
  final double debit;
  final double credit;
  final double netExpense;
  final double sharePct;

  const _EsRow({
    required this.expenseLedger,
    required this.group,
    required this.type,
    required this.vouchers,
    required this.debit,
    required this.credit,
    required this.netExpense,
    required this.sharePct,
  });
}

class _ExpenseSummaryView extends StatelessWidget {
  final dynamic rawData;
  final NumberFormat amountFormat;

  const _ExpenseSummaryView({
    required this.rawData,
    required this.amountFormat,
  });

  static String _pickText(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      final v = row[k];
      if (v != null) {
        final s = v.toString().trim();
        if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
      }
    }
    return '';
  }

  static double? _tryNumber(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    final s = v.toString().replaceAll(',', '').replaceAll('₹', '').replaceAll('%', '').trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return null;
    return double.tryParse(s);
  }

  static double? _pickNumber(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      if (row.containsKey(k)) {
        final parsed = _tryNumber(row[k]);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static List<Map<String, dynamic>> _extractRows(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      for (final k in const [
        'rows',
        'data',
        'items',
        'entries',
        'expenses',
        'expense_summary',
        'ledgers',
        'accounts',
        'records',
        'results',
      ]) {
        final v = map[k];
        if (v is List) {
          final rows =
              v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          if (rows.isNotEmpty) return rows;
        }
        if (v is Map) {
          final nested = _extractRows(v);
          if (nested.isNotEmpty) return nested;
        }
      }
      for (final v in map.values) {
        if (v is List) {
          final rows =
              v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          if (rows.isNotEmpty) return rows;
        }
      }
    }
    return const [];
  }

  List<_EsRow> _parse(dynamic raw) {
    final rows = _extractRows(raw);
    final drafts = rows.map((row) {
      final ledger = _pickText(
        row,
        const [
          'expense_ledger',
          'account_name',
          'ledger_name',
          'ledger',
          'name',
          'account',
          'particulars',
        ],
      );
      final group = _pickText(
        row,
        const [
          'group_name',
          'group',
          'account_group',
          'parent_group',
          'sub_group',
          'category',
        ],
      );
      final rawType = _pickText(
        row,
        const [
          'type',
          'expense_type',
          'account_type',
          'classification',
          'nature',
          'section',
        ],
      );
      final vouchers = (_pickNumber(
                row,
                const ['vouchers', 'voucher_count', 'entry_count', 'entries', 'count', 'txns'],
              ) ??
              0)
          .round();
      final debit = _pickNumber(
            row,
            const ['debit', 'total_debit', 'debit_total', 'dr', 'dr_amount'],
          ) ??
          0;
      final credit = _pickNumber(
            row,
            const ['credit', 'total_credit', 'credit_total', 'cr', 'cr_amount'],
          ) ??
          0;
      final netExpense = _pickNumber(
            row,
            const ['net_expense', 'net', 'amount', 'balance', 'net_amount', 'total'],
          ) ??
          (debit - credit);
      final sharePct = _pickNumber(
        row,
        const ['share_pct', 'share_percent', 'share_percentage', 'share', 'percentage', 'pct'],
      );

      return (
        ledger: ledger.isEmpty ? '—' : ledger,
        group: group.isEmpty ? '—' : group,
        type: rawType.isEmpty ? '—' : ErpFormat.titleize(rawType),
        vouchers: vouchers,
        debit: debit,
        credit: credit,
        netExpense: netExpense,
        sharePct: sharePct,
      );
    }).toList();

    final totalNet = drafts.fold<double>(0, (acc, d) => acc + d.netExpense);

    return drafts.map((d) {
      final share = d.sharePct ?? (totalNet > 0 ? (d.netExpense / totalNet) * 100 : 0);
      return _EsRow(
        expenseLedger: d.ledger,
        group: d.group,
        type: d.type,
        vouchers: d.vouchers,
        debit: d.debit,
        credit: d.credit,
        netExpense: d.netExpense,
        sharePct: share,
      );
    }).toList();
  }

  String _formatInr(double value) {
    final absFormatted = amountFormat.format(value.abs());
    return value < 0 ? '-₹$absFormatted' : '₹$absFormatted';
  }

  String _formatDrCr(double value) => value == 0 ? '—' : _formatInr(value);

  String _formatShare(double pct) => '${pct.toStringAsFixed(2)}%';

  Widget _buildHeaderCell(String label, {TextAlign align = TextAlign.left}) {
    return Text(
      label,
      textAlign: align,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
        color: AppColors.ink500,
      ),
    );
  }

  Widget _buildWideTable(List<_EsRow> rows) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.borderStrong, width: 1),
              ),
            ),
            child: Row(
              children: [
                Expanded(flex: 3, child: _buildHeaderCell('EXPENSE LEDGER')),
                const SizedBox(width: 10),
                Expanded(flex: 2, child: _buildHeaderCell('GROUP')),
                const SizedBox(width: 10),
                SizedBox(width: 96, child: _buildHeaderCell('TYPE')),
                const SizedBox(width: 10),
                SizedBox(width: 78, child: _buildHeaderCell('VOUCHERS', align: TextAlign.right)),
                const SizedBox(width: 10),
                SizedBox(width: 100, child: _buildHeaderCell('DEBIT', align: TextAlign.right)),
                const SizedBox(width: 10),
                SizedBox(width: 100, child: _buildHeaderCell('CREDIT', align: TextAlign.right)),
                const SizedBox(width: 10),
                SizedBox(width: 110, child: _buildHeaderCell('NET EXPENSE', align: TextAlign.right)),
                const SizedBox(width: 10),
                SizedBox(width: 72, child: _buildHeaderCell('SHARE%', align: TextAlign.right)),
              ],
            ),
          ),
          for (final r in rows)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.border, width: 0.8),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      r.expenseLedger,
                      softWrap: true,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: Text(
                      r.group,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.ink500),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 96,
                    child: Text(
                      r.type,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.ink700),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 78,
                    child: Text(
                      '${r.vouchers}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.ink700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 100,
                    child: Text(
                      _formatDrCr(r.debit),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: r.debit == 0 ? AppColors.ink400 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 100,
                    child: Text(
                      _formatDrCr(r.credit),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: r.credit == 0 ? AppColors.ink400 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 110,
                    child: Text(
                      _formatInr(r.netExpense),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: r.netExpense < 0 ? AppColors.rose600 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 72,
                    child: Text(
                      _formatShare(r.sharePct),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCardList(List<_EsRow> rows) {
    return Column(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'EXPENSE LEDGER',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink400,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              rows[i].expenseLedger,
                              softWrap: true,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          rows[i].type,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(
                                text: 'GROUP: ',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink400,
                                ),
                              ),
                              TextSpan(
                                text: rows[i].group,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.ink700,
                                ),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'VOUCHERS: ${rows[i].vouchers}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink500,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.only(top: 9),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: AppColors.border, width: 0.8),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _metricCell(
                            'DEBIT',
                            _formatDrCr(rows[i].debit),
                            color: rows[i].debit == 0 ? AppColors.ink400 : AppColors.ink900,
                          ),
                        ),
                        Expanded(
                          child: _metricCell(
                            'CREDIT',
                            _formatDrCr(rows[i].credit),
                            align: CrossAxisAlignment.center,
                            color: rows[i].credit == 0 ? AppColors.ink400 : AppColors.ink900,
                          ),
                        ),
                        Expanded(
                          child: _metricCell(
                            'NET EXPENSE',
                            _formatInr(rows[i].netExpense),
                            align: CrossAxisAlignment.end,
                            bold: true,
                            color: rows[i].netExpense < 0
                                ? AppColors.rose600
                                : AppColors.ink900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      const Text(
                        'SHARE%: ',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink400,
                        ),
                      ),
                      Text(
                        _formatShare(rows[i].sharePct),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _metricCell(
    String label,
    String value, {
    CrossAxisAlignment align = CrossAxisAlignment.start,
    bool bold = false,
    Color color = AppColors.ink900,
  }) {
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.ink400,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _parse(rawData);
    if (rows.isEmpty) {
      return const EmptyStateView(
        icon: Icons.table_rows_outlined,
        title: 'No rows for selected period',
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 820) {
          return _buildWideTable(rows);
        }
        return _buildCardList(rows);
      },
    );
  }
}

class _SrRow {
  final String date;
  final String invoiceNo;
  final String customer;
  final String gstin;
  final double taxable;
  final double totalGst;
  final double grandTotal;
  final String status;

  const _SrRow({
    required this.date,
    required this.invoiceNo,
    required this.customer,
    required this.gstin,
    required this.taxable,
    required this.totalGst,
    required this.grandTotal,
    required this.status,
  });
}

class _SalesRegisterView extends StatelessWidget {
  final dynamic rawData;
  final NumberFormat amountFormat;

  const _SalesRegisterView({
    required this.rawData,
    required this.amountFormat,
  });

  static String _pickText(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      final v = row[k];
      if (v != null) {
        final s = v.toString().trim();
        if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
      }
    }
    return '';
  }

  static double? _tryNumber(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    final s = v.toString().replaceAll(',', '').replaceAll('₹', '').trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return null;
    return double.tryParse(s);
  }

  static double? _pickNumber(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      if (row.containsKey(k)) {
        final parsed = _tryNumber(row[k]);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static List<Map<String, dynamic>> _extractRows(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      for (final k in const [
        'rows',
        'data',
        'items',
        'invoices',
        'sales',
        'entries',
        'records',
        'results',
      ]) {
        final v = map[k];
        if (v is List) {
          final rows =
              v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          if (rows.isNotEmpty) return rows;
        }
        if (v is Map) {
          final nested = _extractRows(v);
          if (nested.isNotEmpty) return nested;
        }
      }
      for (final v in map.values) {
        if (v is List) {
          final rows =
              v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          if (rows.isNotEmpty) return rows;
        }
      }
    }
    return const [];
  }

  List<_SrRow> _parse(dynamic raw) {
    final rows = _extractRows(raw);
    return rows.map((row) {
      final rawDate = _pickText(
        row,
        const [
          'date',
          'invoice_date',
          'doc_date',
          'voucher_date',
          'txn_date',
          'transaction_date',
        ],
      );
      final date = rawDate.isEmpty ? '—' : ErpFormat.date(rawDate);

      final invoiceNo = _pickText(
        row,
        const [
          'invoice_no',
          'invoice_number',
          'doc_no',
          'voucher_no',
          'bill_no',
          'number',
          'ref_no',
        ],
      );

      final customer = _pickText(
        row,
        const [
          'customer_name',
          'customer',
          'party_name',
          'party',
          'buyer_name',
          'name',
        ],
      );

      final gstin = _pickText(
        row,
        const [
          'gstin',
          'customer_gstin',
          'party_gstin',
          'buyer_gstin',
          'gst_no',
          'gst_number',
        ],
      );

      final taxable = _pickNumber(
            row,
            const [
              'taxable_amount',
              'taxable_value',
              'taxable',
              'subtotal',
              'sub_total',
              'base_amount',
              'net_amount',
            ],
          ) ??
          0;

      final explicitGst = _pickNumber(
        row,
        const [
          'total_gst',
          'gst_total',
          'total_tax',
          'tax_total',
          'tax_amount',
          'gst_amount',
          'gst',
        ],
      );
      final cgst = _pickNumber(row, const ['cgst', 'cgst_amount', 'total_cgst']) ?? 0;
      final sgst = _pickNumber(row, const ['sgst', 'sgst_amount', 'total_sgst']) ?? 0;
      final igst = _pickNumber(row, const ['igst', 'igst_amount', 'total_igst']) ?? 0;
      final cess = _pickNumber(row, const ['cess', 'cess_amount', 'total_cess']) ?? 0;
      final totalGst = explicitGst ?? (cgst + sgst + igst + cess);

      final grandTotal = _pickNumber(
            row,
            const [
              'grand_total',
              'total_amount',
              'invoice_total',
              'invoice_amount',
              'total',
              'amount',
            ],
          ) ??
          (taxable + totalGst);

      final status = _pickText(row, const ['status', 'state']);

      return _SrRow(
        date: date,
        invoiceNo: invoiceNo,
        customer: customer.isEmpty ? '—' : customer,
        gstin: gstin,
        taxable: taxable,
        totalGst: totalGst,
        grandTotal: grandTotal,
        status: status.isEmpty ? '—' : status,
      );
    }).toList();
  }

  String _formatInr(double value) {
    final absFormatted = amountFormat.format(value.abs());
    return value < 0 ? '-₹$absFormatted' : '₹$absFormatted';
  }

  String _formatOrDash(double value) => value == 0 ? '—' : _formatInr(value);

  Widget _buildHeaderCell(String label, {TextAlign align = TextAlign.left}) {
    return Text(
      label,
      textAlign: align,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
        color: AppColors.ink500,
      ),
    );
  }

  Widget _buildWideTable(List<_SrRow> rows) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.borderStrong, width: 1),
              ),
            ),
            child: Row(
              children: [
                SizedBox(width: 96, child: _buildHeaderCell('DATE')),
                const SizedBox(width: 10),
                SizedBox(width: 96, child: _buildHeaderCell('INVOICE#')),
                const SizedBox(width: 10),
                Expanded(flex: 3, child: _buildHeaderCell('CUSTOMER')),
                const SizedBox(width: 10),
                SizedBox(width: 142, child: _buildHeaderCell('GSTIN')),
                const SizedBox(width: 10),
                SizedBox(width: 100, child: _buildHeaderCell('TAXABLE', align: TextAlign.right)),
                const SizedBox(width: 10),
                SizedBox(width: 98, child: _buildHeaderCell('TOTAL GST', align: TextAlign.right)),
                const SizedBox(width: 10),
                SizedBox(width: 108, child: _buildHeaderCell('GRAND TOTAL', align: TextAlign.right)),
                const SizedBox(width: 10),
                SizedBox(width: 86, child: _buildHeaderCell('STATUS', align: TextAlign.center)),
              ],
            ),
          ),
          for (final r in rows)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.border, width: 0.8),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 96,
                    child: Text(
                      r.date,
                      style: const TextStyle(fontSize: 13, color: AppColors.ink900),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 96,
                    child: Text(
                      r.invoiceNo.isEmpty ? '—' : r.invoiceNo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: r.invoiceNo.isEmpty ? FontWeight.w400 : FontWeight.w700,
                        fontFamily: r.invoiceNo.isEmpty ? null : 'monospace',
                        color: r.invoiceNo.isEmpty ? AppColors.ink400 : AppColors.ink900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 3,
                    child: Text(
                      r.customer,
                      softWrap: true,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 142,
                    child: Text(
                      r.gstin.isEmpty ? '—' : r.gstin,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontFamily: r.gstin.isEmpty ? null : 'monospace',
                        color: r.gstin.isEmpty ? AppColors.ink400 : AppColors.ink500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 100,
                    child: Text(
                      _formatOrDash(r.taxable),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: r.taxable == 0 ? AppColors.ink400 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 98,
                    child: Text(
                      _formatOrDash(r.totalGst),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: r.totalGst == 0 ? AppColors.ink400 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 108,
                    child: Text(
                      _formatInr(r.grandTotal),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 86,
                    child: Center(
                      child: r.status == '—'
                          ? const Text('—', style: TextStyle(color: AppColors.ink400))
                          : StatusBadge(status: r.status),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCardList(List<_SrRow> rows) {
    return Column(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: rows[i].date,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink500,
                                ),
                              ),
                              if (rows[i].invoiceNo.isNotEmpty) ...[
                                const TextSpan(
                                  text: '  ·  ',
                                  style: TextStyle(color: AppColors.ink400),
                                ),
                                TextSpan(
                                  text: rows[i].invoiceNo,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'monospace',
                                    color: AppColors.ink900,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (rows[i].status != '—') StatusBadge(status: rows[i].status),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'CUSTOMER',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink400,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    rows[i].customer,
                    softWrap: true,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(
                          text: 'GSTIN: ',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink400,
                          ),
                        ),
                        TextSpan(
                          text: rows[i].gstin.isEmpty ? '—' : rows[i].gstin,
                          style: TextStyle(
                            fontSize: 12,
                            fontFamily: rows[i].gstin.isEmpty ? null : 'monospace',
                            color: rows[i].gstin.isEmpty
                                ? AppColors.ink400
                                : AppColors.ink700,
                          ),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.only(top: 9),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: AppColors.border, width: 0.8),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _amountCell(
                            'TAXABLE',
                            _formatOrDash(rows[i].taxable),
                            color: rows[i].taxable == 0
                                ? AppColors.ink400
                                : AppColors.ink900,
                          ),
                        ),
                        Expanded(
                          child: _amountCell(
                            'TOTAL GST',
                            _formatOrDash(rows[i].totalGst),
                            align: CrossAxisAlignment.center,
                            color: rows[i].totalGst == 0
                                ? AppColors.ink400
                                : AppColors.ink900,
                          ),
                        ),
                        Expanded(
                          child: _amountCell(
                            'GRAND TOTAL',
                            _formatInr(rows[i].grandTotal),
                            align: CrossAxisAlignment.end,
                            bold: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _amountCell(
    String label,
    String value, {
    CrossAxisAlignment align = CrossAxisAlignment.start,
    bool bold = false,
    Color color = AppColors.ink900,
  }) {
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.ink400,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _parse(rawData);
    if (rows.isEmpty) {
      return const EmptyStateView(
        icon: Icons.table_rows_outlined,
        title: 'No rows for selected period',
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 840) {
          return _buildWideTable(rows);
        }
        return _buildCardList(rows);
      },
    );
  }
}

class _SsiRow {
  final String date;
  final String invoiceNo;
  final String customer;
  final int items;
  final double qty;
  final double taxable;
  final double tax;
  final double total;
  final double balance;
  final String status;

  const _SsiRow({
    required this.date,
    required this.invoiceNo,
    required this.customer,
    required this.items,
    required this.qty,
    required this.taxable,
    required this.tax,
    required this.total,
    required this.balance,
    required this.status,
  });
}

class _SalesSummaryInvoiceView extends StatelessWidget {
  final dynamic rawData;
  final NumberFormat amountFormat;

  const _SalesSummaryInvoiceView({
    required this.rawData,
    required this.amountFormat,
  });

  static String _pickText(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      final v = row[k];
      if (v != null) {
        final s = v.toString().trim();
        if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
      }
    }
    return '';
  }

  static double? _tryNumber(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    final s = v.toString().replaceAll(',', '').replaceAll('₹', '').trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return null;
    return double.tryParse(s);
  }

  static double? _pickNumber(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      if (row.containsKey(k)) {
        final parsed = _tryNumber(row[k]);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static List<Map<String, dynamic>> _extractRows(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      for (final k in const [
        'rows',
        'data',
        'items',
        'invoices',
        'sales',
        'entries',
        'records',
        'results',
      ]) {
        final v = map[k];
        if (v is List) {
          final rows =
              v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          if (rows.isNotEmpty) return rows;
        }
        if (v is Map) {
          final nested = _extractRows(v);
          if (nested.isNotEmpty) return nested;
        }
      }
      for (final v in map.values) {
        if (v is List) {
          final rows =
              v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          if (rows.isNotEmpty) return rows;
        }
      }
    }
    return const [];
  }

  List<_SsiRow> _parse(dynamic raw) {
    final rows = _extractRows(raw);
    return rows.map((row) {
      final rawDate = _pickText(
        row,
        const [
          'date',
          'invoice_date',
          'doc_date',
          'voucher_date',
          'txn_date',
          'transaction_date',
        ],
      );
      final date = rawDate.isEmpty ? '—' : ErpFormat.date(rawDate);

      final invoiceNo = _pickText(
        row,
        const [
          'invoice_no',
          'invoice_number',
          'invoice',
          'doc_no',
          'voucher_no',
          'bill_no',
          'number',
          'ref_no',
        ],
      );

      final customer = _pickText(
        row,
        const [
          'customer_name',
          'customer',
          'party_name',
          'party',
          'buyer_name',
          'name',
        ],
      );

      final items = (_pickNumber(
                row,
                const ['items_count', 'item_count', 'items', 'line_count', 'lines_count'],
              ) ??
              (row['lines'] is List ? (row['lines'] as List).length.toDouble() : 0))
          .round();

      final qty = _pickNumber(
            row,
            const ['qty', 'total_qty', 'quantity', 'total_quantity'],
          ) ??
          0;

      final taxable = _pickNumber(
            row,
            const [
              'taxable_amount',
              'taxable_value',
              'taxable',
              'subtotal',
              'sub_total',
              'base_amount',
            ],
          ) ??
          0;

      final explicitTax = _pickNumber(
        row,
        const [
          'tax',
          'total_tax',
          'tax_total',
          'tax_amount',
          'total_gst',
          'gst_total',
          'gst_amount',
          'gst',
        ],
      );
      final cgst = _pickNumber(row, const ['cgst', 'cgst_amount', 'total_cgst']) ?? 0;
      final sgst = _pickNumber(row, const ['sgst', 'sgst_amount', 'total_sgst']) ?? 0;
      final igst = _pickNumber(row, const ['igst', 'igst_amount', 'total_igst']) ?? 0;
      final cess = _pickNumber(row, const ['cess', 'cess_amount', 'total_cess']) ?? 0;
      final tax = explicitTax ?? (cgst + sgst + igst + cess);

      final total = _pickNumber(
            row,
            const [
              'grand_total',
              'total_amount',
              'invoice_total',
              'invoice_amount',
              'total',
              'net_amount',
              'amount',
            ],
          ) ??
          (taxable + tax);

      final explicitBalance = _pickNumber(
        row,
        const [
          'balance',
          'balance_due',
          'balance_amount',
          'due_amount',
          'amount_due',
          'pending_amount',
          'pending',
          'outstanding',
          'outstanding_amount',
          'unpaid_amount',
          'unpaid',
          'remaining_amount',
          'due',
        ],
      );
      final paid = _pickNumber(
        row,
        const [
          'paid_amount',
          'amount_paid',
          'received_amount',
          'amount_received',
          'settled_amount',
          'paid',
        ],
      );
      final balance = explicitBalance ?? (paid != null ? (total - paid) : 0);

      final status = _pickText(row, const ['status', 'state']);

      return _SsiRow(
        date: date,
        invoiceNo: invoiceNo,
        customer: customer.isEmpty ? '—' : customer,
        items: items,
        qty: qty,
        taxable: taxable,
        tax: tax,
        total: total,
        balance: balance,
        status: status.isEmpty ? '—' : status,
      );
    }).toList();
  }

  String _formatInr(double value) {
    final absFormatted = amountFormat.format(value.abs());
    return value < 0 ? '-₹$absFormatted' : '₹$absFormatted';
  }

  String _formatOrDash(double value) => value == 0 ? '—' : _formatInr(value);

  Widget _buildHeaderCell(String label, {TextAlign align = TextAlign.left}) {
    return Text(
      label,
      textAlign: align,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
        color: AppColors.ink500,
      ),
    );
  }

  Widget _buildWideTable(List<_SsiRow> rows) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.borderStrong, width: 1),
              ),
            ),
            child: Row(
              children: [
                SizedBox(width: 90, child: _buildHeaderCell('DATE')),
                const SizedBox(width: 8),
                SizedBox(width: 90, child: _buildHeaderCell('INVOICE')),
                const SizedBox(width: 8),
                Expanded(flex: 3, child: _buildHeaderCell('CUSTOMER')),
                const SizedBox(width: 8),
                SizedBox(width: 56, child: _buildHeaderCell('ITEMS', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 58, child: _buildHeaderCell('QTY', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 92, child: _buildHeaderCell('TAXABLE', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 86, child: _buildHeaderCell('TAX', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 96, child: _buildHeaderCell('TOTAL', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 92, child: _buildHeaderCell('BALANCE', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 84, child: _buildHeaderCell('STATUS', align: TextAlign.center)),
              ],
            ),
          ),
          for (final r in rows)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.border, width: 0.8),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 90,
                    child: Text(
                      r.date,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.ink900),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 90,
                    child: Text(
                      r.invoiceNo.isEmpty ? '—' : r.invoiceNo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: r.invoiceNo.isEmpty ? FontWeight.w400 : FontWeight.w700,
                        fontFamily: r.invoiceNo.isEmpty ? null : 'monospace',
                        color: r.invoiceNo.isEmpty ? AppColors.ink400 : AppColors.ink900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: Text(
                      r.customer,
                      softWrap: true,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 56,
                    child: Text(
                      '${r.items}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.ink700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 58,
                    child: Text(
                      ErpFormat.number(r.qty),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.ink700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 92,
                    child: Text(
                      _formatOrDash(r.taxable),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: r.taxable == 0 ? AppColors.ink400 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 86,
                    child: Text(
                      _formatOrDash(r.tax),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: r.tax == 0 ? AppColors.ink400 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 96,
                    child: Text(
                      _formatInr(r.total),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 92,
                    child: Text(
                      _formatInr(r.balance),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: r.balance == 0
                            ? AppColors.ink500
                            : (r.balance > 0 ? AppColors.rose600 : AppColors.emerald600),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 84,
                    child: Center(
                      child: r.status == '—'
                          ? const Text('—', style: TextStyle(color: AppColors.ink400))
                          : StatusBadge(status: r.status),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCardList(List<_SsiRow> rows) {
    return Column(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: rows[i].date,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink500,
                                ),
                              ),
                              if (rows[i].invoiceNo.isNotEmpty) ...[
                                const TextSpan(
                                  text: '  ·  ',
                                  style: TextStyle(color: AppColors.ink400),
                                ),
                                TextSpan(
                                  text: rows[i].invoiceNo,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'monospace',
                                    color: AppColors.ink900,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (rows[i].status != '—') StatusBadge(status: rows[i].status),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'CUSTOMER',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink400,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    rows[i].customer,
                    softWrap: true,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        'ITEMS: ${rows[i].items}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink500,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Text(
                        'QTY: ${ErpFormat.number(rows[i].qty)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink500,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.only(top: 9),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: AppColors.border, width: 0.8),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _cell(
                            'TAXABLE',
                            _formatOrDash(rows[i].taxable),
                            color: rows[i].taxable == 0
                                ? AppColors.ink400
                                : AppColors.ink900,
                          ),
                        ),
                        Expanded(
                          child: _cell(
                            'TAX',
                            _formatOrDash(rows[i].tax),
                            align: CrossAxisAlignment.center,
                            color: rows[i].tax == 0
                                ? AppColors.ink400
                                : AppColors.ink900,
                          ),
                        ),
                        Expanded(
                          child: _cell(
                            'TOTAL',
                            _formatInr(rows[i].total),
                            align: CrossAxisAlignment.end,
                            bold: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      const Text(
                        'BALANCE: ',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink400,
                        ),
                      ),
                      Text(
                        _formatInr(rows[i].balance),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: rows[i].balance == 0
                              ? AppColors.ink500
                              : (rows[i].balance > 0
                                  ? AppColors.rose600
                                  : AppColors.emerald600),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _cell(
    String label,
    String value, {
    CrossAxisAlignment align = CrossAxisAlignment.start,
    bool bold = false,
    Color color = AppColors.ink900,
  }) {
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.ink400,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _parse(rawData);
    if (rows.isEmpty) {
      return const EmptyStateView(
        icon: Icons.table_rows_outlined,
        title: 'No rows for selected period',
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 960) {
          return _buildWideTable(rows);
        }
        return _buildCardList(rows);
      },
    );
  }
}

class _TcsRow {
  final String date;
  final String voucher;
  final String type;
  final String party;
  final String pan;
  final String tcsLedger;
  final double debit;
  final double credit;
  final double netTcs;

  const _TcsRow({
    required this.date,
    required this.voucher,
    required this.type,
    required this.party,
    required this.pan,
    required this.tcsLedger,
    required this.debit,
    required this.credit,
    required this.netTcs,
  });
}

class _TcsReportView extends StatelessWidget {
  final dynamic rawData;
  final NumberFormat amountFormat;

  const _TcsReportView({
    required this.rawData,
    required this.amountFormat,
  });

  static String _pickText(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      final v = row[k];
      if (v != null) {
        final s = v.toString().trim();
        if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
      }
    }
    return '';
  }

  static double? _tryNumber(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    final s = v.toString().replaceAll(',', '').replaceAll('₹', '').trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return null;
    return double.tryParse(s);
  }

  static double? _pickNumber(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      if (row.containsKey(k)) {
        final parsed = _tryNumber(row[k]);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static List<Map<String, dynamic>> _extractRows(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      for (final k in const [
        'rows',
        'data',
        'items',
        'entries',
        'transactions',
        'vouchers',
        'records',
        'results',
      ]) {
        final v = map[k];
        if (v is List) {
          final rows =
              v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          if (rows.isNotEmpty) return rows;
        }
        if (v is Map) {
          final nested = _extractRows(v);
          if (nested.isNotEmpty) return nested;
        }
      }
      for (final v in map.values) {
        if (v is List) {
          final rows =
              v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          if (rows.isNotEmpty) return rows;
        }
      }
    }
    return const [];
  }

  List<_TcsRow> _parse(dynamic raw) {
    final rows = _extractRows(raw);
    return rows.map((row) {
      final rawDate = _pickText(
        row,
        const [
          'date',
          'entry_date',
          'voucher_date',
          'doc_date',
          'txn_date',
          'transaction_date',
          'posting_date',
        ],
      );
      final date = rawDate.isEmpty ? '—' : ErpFormat.date(rawDate);

      final voucher = _pickText(
        row,
        const [
          'voucher_no',
          'voucher_number',
          'voucher',
          'doc_no',
          'entry_no',
          'invoice_no',
          'ref_no',
          'reference_no',
          'number',
        ],
      );

      final rawType = _pickText(
        row,
        const [
          'type',
          'voucher_type',
          'doc_type',
          'source_type',
          'source',
          'entry_type',
          'txn_type',
        ],
      );
      final type = rawType.isEmpty ? '—' : ErpFormat.titleize(rawType);

      final party = _pickText(
        row,
        const [
          'party_name',
          'party',
          'customer_name',
          'customer',
          'vendor_name',
          'supplier_name',
          'buyer_name',
          'name',
        ],
      );

      final pan = _pickText(
        row,
        const [
          'pan',
          'party_pan',
          'customer_pan',
          'pan_no',
          'pan_number',
        ],
      );

      final tcsLedger = _pickText(
        row,
        const [
          'tcs_ledger',
          'ledger_name',
          'account_name',
          'ledger',
          'account',
          'tcs_account',
          'tcs_section',
        ],
      );

      final debit = _pickNumber(
            row,
            const ['debit', 'total_debit', 'debit_total', 'dr', 'dr_amount'],
          ) ??
          0;
      final credit = _pickNumber(
            row,
            const ['credit', 'total_credit', 'credit_total', 'cr', 'cr_amount'],
          ) ??
          0;
      final netTcs = _pickNumber(
            row,
            const ['net_tcs', 'tcs_amount', 'net_amount', 'net', 'amount', 'balance'],
          ) ??
          (credit - debit);

      return _TcsRow(
        date: date,
        voucher: voucher,
        type: type,
        party: party.isEmpty ? '—' : party,
        pan: pan,
        tcsLedger: tcsLedger.isEmpty ? '—' : tcsLedger,
        debit: debit,
        credit: credit,
        netTcs: netTcs,
      );
    }).toList();
  }

  String _formatInr(double value) {
    final absFormatted = amountFormat.format(value.abs());
    return value < 0 ? '-₹$absFormatted' : '₹$absFormatted';
  }

  String _formatOrDash(double value) => value == 0 ? '—' : _formatInr(value);

  Widget _buildHeaderCell(String label, {TextAlign align = TextAlign.left}) {
    return Text(
      label,
      textAlign: align,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
        color: AppColors.ink500,
      ),
    );
  }

  Widget _buildWideTable(List<_TcsRow> rows) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.borderStrong, width: 1),
              ),
            ),
            child: Row(
              children: [
                SizedBox(width: 90, child: _buildHeaderCell('DATE')),
                const SizedBox(width: 8),
                SizedBox(width: 92, child: _buildHeaderCell('VOUCHER')),
                const SizedBox(width: 8),
                SizedBox(width: 88, child: _buildHeaderCell('TYPE')),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: _buildHeaderCell('PARTY')),
                const SizedBox(width: 8),
                SizedBox(width: 108, child: _buildHeaderCell('PAN')),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: _buildHeaderCell('TCS LEDGER')),
                const SizedBox(width: 8),
                SizedBox(width: 94, child: _buildHeaderCell('DEBIT', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 94, child: _buildHeaderCell('CREDIT', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 98, child: _buildHeaderCell('NET TCS', align: TextAlign.right)),
              ],
            ),
          ),
          for (final r in rows)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.border, width: 0.8),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 90,
                    child: Text(
                      r.date,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.ink900),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 92,
                    child: Text(
                      r.voucher.isEmpty ? '—' : r.voucher,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: r.voucher.isEmpty ? FontWeight.w400 : FontWeight.w700,
                        fontFamily: r.voucher.isEmpty ? null : 'monospace',
                        color: r.voucher.isEmpty ? AppColors.ink400 : AppColors.ink900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 88,
                    child: Text(
                      r.type,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.ink700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: Text(
                      r.party,
                      softWrap: true,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 108,
                    child: Text(
                      r.pan.isEmpty ? '—' : r.pan,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontFamily: r.pan.isEmpty ? null : 'monospace',
                        color: r.pan.isEmpty ? AppColors.ink400 : AppColors.ink500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: Text(
                      r.tcsLedger,
                      softWrap: true,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.ink700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 94,
                    child: Text(
                      _formatOrDash(r.debit),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: r.debit == 0 ? AppColors.ink400 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 94,
                    child: Text(
                      _formatOrDash(r.credit),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: r.credit == 0 ? AppColors.ink400 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 98,
                    child: Text(
                      _formatInr(r.netTcs),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: r.netTcs < 0 ? AppColors.rose600 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCardList(List<_TcsRow> rows) {
    return Column(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: rows[i].date,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink500,
                                ),
                              ),
                              if (rows[i].voucher.isNotEmpty) ...[
                                const TextSpan(
                                  text: '  ·  ',
                                  style: TextStyle(color: AppColors.ink400),
                                ),
                                TextSpan(
                                  text: rows[i].voucher,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'monospace',
                                    color: AppColors.ink900,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          rows[i].type,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'PARTY',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink400,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    rows[i].party,
                    softWrap: true,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            const TextSpan(
                              text: 'PAN: ',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink400,
                              ),
                            ),
                            TextSpan(
                              text: rows[i].pan.isEmpty ? '—' : rows[i].pan,
                              style: TextStyle(
                                fontSize: 12,
                                fontFamily: rows[i].pan.isEmpty ? null : 'monospace',
                                color: rows[i].pan.isEmpty
                                    ? AppColors.ink400
                                    : AppColors.ink700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(
                          text: 'TCS LEDGER: ',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink400,
                          ),
                        ),
                        TextSpan(
                          text: rows[i].tcsLedger,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.ink700,
                          ),
                        ),
                      ],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.only(top: 9),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: AppColors.border, width: 0.8),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _cell(
                            'DEBIT',
                            _formatOrDash(rows[i].debit),
                            color: rows[i].debit == 0
                                ? AppColors.ink400
                                : AppColors.ink900,
                          ),
                        ),
                        Expanded(
                          child: _cell(
                            'CREDIT',
                            _formatOrDash(rows[i].credit),
                            align: CrossAxisAlignment.center,
                            color: rows[i].credit == 0
                                ? AppColors.ink400
                                : AppColors.ink900,
                          ),
                        ),
                        Expanded(
                          child: _cell(
                            'NET TCS',
                            _formatInr(rows[i].netTcs),
                            align: CrossAxisAlignment.end,
                            bold: true,
                            color: rows[i].netTcs < 0
                                ? AppColors.rose600
                                : AppColors.ink900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _cell(
    String label,
    String value, {
    CrossAxisAlignment align = CrossAxisAlignment.start,
    bool bold = false,
    Color color = AppColors.ink900,
  }) {
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.ink400,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _parse(rawData);
    if (rows.isEmpty) {
      return const EmptyStateView(
        icon: Icons.table_rows_outlined,
        title: 'No rows for selected period',
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 960) {
          return _buildWideTable(rows);
        }
        return _buildCardList(rows);
      },
    );
  }
}

class _TdsRow {
  final String date;
  final String source;
  final String refVoucher;
  final String employeeParty;
  final String pan;
  final String tdsLedger;
  final double grossBase;
  final double tdsDeducted;
  final String status;

  const _TdsRow({
    required this.date,
    required this.source,
    required this.refVoucher,
    required this.employeeParty,
    required this.pan,
    required this.tdsLedger,
    required this.grossBase,
    required this.tdsDeducted,
    required this.status,
  });
}

class _TdsReportView extends StatelessWidget {
  final dynamic rawData;
  final NumberFormat amountFormat;

  const _TdsReportView({
    required this.rawData,
    required this.amountFormat,
  });

  static String _pickText(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      final v = row[k];
      if (v != null) {
        final s = v.toString().trim();
        if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
      }
    }
    return '';
  }

  static double? _tryNumber(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    final s = v.toString().replaceAll(',', '').replaceAll('₹', '').trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return null;
    return double.tryParse(s);
  }

  static double? _pickNumber(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      if (row.containsKey(k)) {
        final parsed = _tryNumber(row[k]);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static List<Map<String, dynamic>> _extractRows(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      for (final k in const [
        'rows',
        'data',
        'items',
        'entries',
        'transactions',
        'vouchers',
        'records',
        'results',
      ]) {
        final v = map[k];
        if (v is List) {
          final rows =
              v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          if (rows.isNotEmpty) return rows;
        }
        if (v is Map) {
          final nested = _extractRows(v);
          if (nested.isNotEmpty) return nested;
        }
      }
      for (final v in map.values) {
        if (v is List) {
          final rows =
              v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          if (rows.isNotEmpty) return rows;
        }
      }
    }
    return const [];
  }

  List<_TdsRow> _parse(dynamic raw) {
    final rows = _extractRows(raw);
    return rows.map((row) {
      final rawDate = _pickText(
        row,
        const [
          'date',
          'entry_date',
          'voucher_date',
          'doc_date',
          'txn_date',
          'transaction_date',
          'posting_date',
          'deduction_date',
        ],
      );
      final date = rawDate.isEmpty ? '—' : ErpFormat.date(rawDate);

      final rawSource = _pickText(
        row,
        const ['source', 'source_type', 'module', 'voucher_type', 'doc_type', 'type'],
      );
      final source = rawSource.isEmpty ? '—' : ErpFormat.titleize(rawSource);

      final refVoucher = _pickText(
        row,
        const [
          'ref_voucher',
          'voucher_no',
          'voucher_number',
          'voucher',
          'ref_no',
          'reference_no',
          'doc_no',
          'entry_no',
          'bill_no',
          'number',
        ],
      );

      final employeeParty = _pickText(
        row,
        const [
          'employee_party',
          'employee_name',
          'party_name',
          'deductee_name',
          'employee',
          'party',
          'vendor_name',
          'supplier_name',
          'name',
        ],
      );

      final pan = _pickText(
        row,
        const ['pan', 'employee_pan', 'party_pan', 'deductee_pan', 'pan_no', 'pan_number'],
      );

      final tdsLedger = _pickText(
        row,
        const [
          'tds_ledger',
          'ledger_name',
          'account_name',
          'tds_account',
          'ledger',
          'account',
          'tds_section',
          'section',
        ],
      );

      final grossBase = _pickNumber(
            row,
            const [
              'gross_base',
              'gross_amount',
              'base_amount',
              'taxable_amount',
              'gross',
              'base',
              'amount',
            ],
          ) ??
          0;

      final tdsDeducted = _pickNumber(
            row,
            const [
              'tds_deducted',
              'tds_amount',
              'deducted_amount',
              'tds',
              'tax_deducted',
              'credit',
              'debit',
            ],
          ) ??
          0;

      final status = _pickText(row, const ['status', 'state']);

      return _TdsRow(
        date: date,
        source: source,
        refVoucher: refVoucher,
        employeeParty: employeeParty.isEmpty ? '—' : employeeParty,
        pan: pan,
        tdsLedger: tdsLedger.isEmpty ? '—' : tdsLedger,
        grossBase: grossBase,
        tdsDeducted: tdsDeducted,
        status: status.isEmpty ? '—' : status,
      );
    }).toList();
  }

  String _formatInr(double value) {
    final absFormatted = amountFormat.format(value.abs());
    return value < 0 ? '-₹$absFormatted' : '₹$absFormatted';
  }

  String _formatOrDash(double value) => value == 0 ? '—' : _formatInr(value);

  Widget _buildHeaderCell(String label, {TextAlign align = TextAlign.left}) {
    return Text(
      label,
      textAlign: align,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
        color: AppColors.ink500,
      ),
    );
  }

  Widget _buildWideTable(List<_TdsRow> rows) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.borderStrong, width: 1),
              ),
            ),
            child: Row(
              children: [
                SizedBox(width: 88, child: _buildHeaderCell('DATE')),
                const SizedBox(width: 8),
                SizedBox(width: 82, child: _buildHeaderCell('SOURCE')),
                const SizedBox(width: 8),
                SizedBox(width: 100, child: _buildHeaderCell('REF/VOUCHER#')),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: _buildHeaderCell('EMPLOYEE/PARTY')),
                const SizedBox(width: 8),
                SizedBox(width: 104, child: _buildHeaderCell('PAN')),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: _buildHeaderCell('TDS/LEDGER')),
                const SizedBox(width: 8),
                SizedBox(width: 98, child: _buildHeaderCell('GROSS/BASE', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 104, child: _buildHeaderCell('TDS DEDUCTED', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 84, child: _buildHeaderCell('STATUS', align: TextAlign.center)),
              ],
            ),
          ),
          for (final r in rows)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.border, width: 0.8),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 88,
                    child: Text(
                      r.date,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.ink900),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 82,
                    child: Text(
                      r.source,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.ink700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 100,
                    child: Text(
                      r.refVoucher.isEmpty ? '—' : r.refVoucher,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: r.refVoucher.isEmpty ? FontWeight.w400 : FontWeight.w700,
                        fontFamily: r.refVoucher.isEmpty ? null : 'monospace',
                        color: r.refVoucher.isEmpty ? AppColors.ink400 : AppColors.ink900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: Text(
                      r.employeeParty,
                      softWrap: true,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 104,
                    child: Text(
                      r.pan.isEmpty ? '—' : r.pan,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontFamily: r.pan.isEmpty ? null : 'monospace',
                        color: r.pan.isEmpty ? AppColors.ink400 : AppColors.ink500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: Text(
                      r.tdsLedger,
                      softWrap: true,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.ink700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 98,
                    child: Text(
                      _formatOrDash(r.grossBase),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: r.grossBase == 0 ? AppColors.ink400 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 104,
                    child: Text(
                      _formatInr(r.tdsDeducted),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 84,
                    child: Center(
                      child: r.status == '—'
                          ? const Text('—', style: TextStyle(color: AppColors.ink400))
                          : StatusBadge(status: r.status),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCardList(List<_TdsRow> rows) {
    return Column(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: rows[i].date,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink500,
                                ),
                              ),
                              if (rows[i].refVoucher.isNotEmpty) ...[
                                const TextSpan(
                                  text: '  ·  ',
                                  style: TextStyle(color: AppColors.ink400),
                                ),
                                TextSpan(
                                  text: rows[i].refVoucher,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'monospace',
                                    color: AppColors.ink900,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (rows[i].status != '—') StatusBadge(status: rows[i].status),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    rows[i].source,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'EMPLOYEE/PARTY',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink400,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    rows[i].employeeParty,
                    softWrap: true,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(
                          text: 'PAN: ',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink400,
                          ),
                        ),
                        TextSpan(
                          text: rows[i].pan.isEmpty ? '—' : rows[i].pan,
                          style: TextStyle(
                            fontSize: 12,
                            fontFamily: rows[i].pan.isEmpty ? null : 'monospace',
                            color: rows[i].pan.isEmpty
                                ? AppColors.ink400
                                : AppColors.ink700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(
                          text: 'TDS/LEDGER: ',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink400,
                          ),
                        ),
                        TextSpan(
                          text: rows[i].tdsLedger,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.ink700,
                          ),
                        ),
                      ],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.only(top: 9),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: AppColors.border, width: 0.8),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _cell(
                            'GROSS/BASE',
                            _formatOrDash(rows[i].grossBase),
                            color: rows[i].grossBase == 0
                                ? AppColors.ink400
                                : AppColors.ink900,
                          ),
                        ),
                        Expanded(
                          child: _cell(
                            'TDS DEDUCTED',
                            _formatInr(rows[i].tdsDeducted),
                            align: CrossAxisAlignment.end,
                            bold: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _cell(
    String label,
    String value, {
    CrossAxisAlignment align = CrossAxisAlignment.start,
    bool bold = false,
    Color color = AppColors.ink900,
  }) {
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.ink400,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _parse(rawData);
    if (rows.isEmpty) {
      return const EmptyStateView(
        icon: Icons.table_rows_outlined,
        title: 'No rows for selected period',
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 960) {
          return _buildWideTable(rows);
        }
        return _buildCardList(rows);
      },
    );
  }
}

class _HsnRow {
  final String hsnSac;
  final String description;
  final String uqc;
  final double totalQty;
  final double ratePct;
  final double totalValue;
  final double taxableValue;
  final double igst;
  final double cgst;
  final double sgst;
  final double cess;

  const _HsnRow({
    required this.hsnSac,
    required this.description,
    required this.uqc,
    required this.totalQty,
    required this.ratePct,
    required this.totalValue,
    required this.taxableValue,
    required this.igst,
    required this.cgst,
    required this.sgst,
    required this.cess,
  });
}

class _HsnSummaryView extends StatelessWidget {
  final dynamic rawData;
  final NumberFormat amountFormat;

  const _HsnSummaryView({
    required this.rawData,
    required this.amountFormat,
  });

  static String _pickText(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      final v = row[k];
      if (v != null) {
        final s = v.toString().trim();
        if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
      }
    }
    return '';
  }

  static double? _tryNumber(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    final s = v.toString().replaceAll(',', '').replaceAll('₹', '').replaceAll('%', '').trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return null;
    return double.tryParse(s);
  }

  static double? _pickNumber(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      if (row.containsKey(k)) {
        final parsed = _tryNumber(row[k]);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static List<Map<String, dynamic>> _extractRows(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      for (final k in const [
        'rows',
        'data',
        'items',
        'hsn',
        'hsn_summary',
        'entries',
        'records',
        'results',
      ]) {
        final v = map[k];
        if (v is List) {
          final rows =
              v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          if (rows.isNotEmpty) return rows;
        }
        if (v is Map) {
          final nested = _extractRows(v);
          if (nested.isNotEmpty) return nested;
        }
      }
      for (final v in map.values) {
        if (v is List) {
          final rows =
              v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          if (rows.isNotEmpty) return rows;
        }
      }
    }
    return const [];
  }

  List<_HsnRow> _parse(dynamic raw) {
    final rows = _extractRows(raw);
    return rows.map((row) {
      final hsnSac = _pickText(
        row,
        const [
          'hsn_sac',
          'hsn_sc',
          'hsn_sac_code',
          'hsn_code',
          'hsnCode',
          'hsnSac',
          'sac_code',
          'sacCode',
          'hsn_number',
          'hsn_or_sac',
          'hsnsac',
          'hsn',
          'sac',
          'code',
        ],
      );
      final description = _pickText(
        row,
        const ['description', 'desc', 'item_name', 'name', 'title'],
      );
      final uqc = _pickText(
        row,
        const ['uqc', 'unit', 'unit_name', 'uom'],
      );
      final totalQty = _pickNumber(
            row,
            const ['total_qty', 'qty', 'quantity', 'total_quantity'],
          ) ??
          0;
      final ratePct = _pickNumber(
            row,
            const ['rate', 'gst_rate', 'tax_rate', 'rate_pct', 'rt'],
          ) ??
          0;
      final taxableValue = _pickNumber(
            row,
            const ['taxable_value', 'taxable_amount', 'txval', 'taxable'],
          ) ??
          0;
      final igst = _pickNumber(row, const ['igst', 'igst_amount', 'iamt', 'total_igst']) ?? 0;
      final cgst = _pickNumber(row, const ['cgst', 'cgst_amount', 'camt', 'total_cgst']) ?? 0;
      final sgst = _pickNumber(row, const ['sgst', 'sgst_amount', 'samt', 'total_sgst']) ?? 0;
      final cess = _pickNumber(row, const ['cess', 'cess_amount', 'csamt', 'total_cess']) ?? 0;
      final totalValue = _pickNumber(
            row,
            const ['total_value', 'val', 'total_amount', 'grand_total', 'total'],
          ) ??
          (taxableValue + igst + cgst + sgst + cess);

      return _HsnRow(
        hsnSac: hsnSac.isEmpty ? '—' : hsnSac,
        description: description.isEmpty ? '—' : description,
        uqc: uqc.isEmpty ? '—' : uqc,
        totalQty: totalQty,
        ratePct: ratePct,
        totalValue: totalValue,
        taxableValue: taxableValue,
        igst: igst,
        cgst: cgst,
        sgst: sgst,
        cess: cess,
      );
    }).toList();
  }

  String _formatInr(double value) {
    final absFormatted = amountFormat.format(value.abs());
    return value < 0 ? '-₹$absFormatted' : '₹$absFormatted';
  }

  String _formatOrDash(double value) => value == 0 ? '—' : _formatInr(value);

  String _formatRate(double rate) =>
      '${rate == rate.roundToDouble() ? rate.toStringAsFixed(0) : rate.toStringAsFixed(2)}%';

  Widget _buildHeaderCell(String label, {TextAlign align = TextAlign.left}) {
    return Text(
      label,
      textAlign: align,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
        color: AppColors.ink500,
      ),
    );
  }

  Widget _buildWideTable(List<_HsnRow> rows) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.borderStrong, width: 1),
              ),
            ),
            child: Row(
              children: [
                SizedBox(width: 86, child: _buildHeaderCell('HSN/SAC')),
                const SizedBox(width: 8),
                Expanded(flex: 3, child: _buildHeaderCell('DESCRIPTION')),
                const SizedBox(width: 8),
                SizedBox(width: 60, child: _buildHeaderCell('UQC')),
                const SizedBox(width: 8),
                SizedBox(width: 72, child: _buildHeaderCell('TOTAL QTY', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 64, child: _buildHeaderCell('RATE(%)', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 96, child: _buildHeaderCell('TOTAL VALUE', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 96, child: _buildHeaderCell('TAXABLE VALUE', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 78, child: _buildHeaderCell('IGST', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 78, child: _buildHeaderCell('CGST', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 78, child: _buildHeaderCell('SGST', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 72, child: _buildHeaderCell('CESS', align: TextAlign.right)),
              ],
            ),
          ),
          for (final r in rows)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.border, width: 0.8),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 86,
                    child: Text(
                      r.hsnSac,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'monospace',
                        color: AppColors.ink900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: Text(
                      r.description,
                      softWrap: true,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.ink900),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 60,
                    child: Text(
                      r.uqc,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.ink500),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 72,
                    child: Text(
                      ErpFormat.number(r.totalQty),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.ink700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 64,
                    child: Text(
                      _formatRate(r.ratePct),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 96,
                    child: Text(
                      _formatInr(r.totalValue),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 96,
                    child: Text(
                      _formatInr(r.taxableValue),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 78,
                    child: Text(
                      _formatOrDash(r.igst),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: r.igst == 0 ? AppColors.ink400 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 78,
                    child: Text(
                      _formatOrDash(r.cgst),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: r.cgst == 0 ? AppColors.ink400 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 78,
                    child: Text(
                      _formatOrDash(r.sgst),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: r.sgst == 0 ? AppColors.ink400 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 72,
                    child: Text(
                      _formatOrDash(r.cess),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: r.cess == 0 ? AppColors.ink400 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCardList(List<_HsnRow> rows) {
    return Column(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'HSN/SAC',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink400,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              rows[i].hsnSac,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                fontFamily: 'monospace',
                                color: AppColors.ink900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _formatRate(rows[i].ratePct),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    rows[i].description,
                    softWrap: true,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: AppColors.ink700),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        'UQC: ${rows[i].uqc}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink500,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Text(
                        'QTY: ${ErpFormat.number(rows[i].totalQty)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink500,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.only(top: 9),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: AppColors.border, width: 0.8),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _cell('TAXABLE VALUE', _formatInr(rows[i].taxableValue)),
                        ),
                        Expanded(
                          child: _cell(
                            'TOTAL VALUE',
                            _formatInr(rows[i].totalValue),
                            align: CrossAxisAlignment.end,
                            bold: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _cell(
                          'IGST',
                          _formatOrDash(rows[i].igst),
                          color: rows[i].igst == 0 ? AppColors.ink400 : AppColors.ink900,
                        ),
                      ),
                      Expanded(
                        child: _cell(
                          'CGST',
                          _formatOrDash(rows[i].cgst),
                          align: CrossAxisAlignment.center,
                          color: rows[i].cgst == 0 ? AppColors.ink400 : AppColors.ink900,
                        ),
                      ),
                      Expanded(
                        child: _cell(
                          'SGST',
                          _formatOrDash(rows[i].sgst),
                          align: CrossAxisAlignment.center,
                          color: rows[i].sgst == 0 ? AppColors.ink400 : AppColors.ink900,
                        ),
                      ),
                      Expanded(
                        child: _cell(
                          'CESS',
                          _formatOrDash(rows[i].cess),
                          align: CrossAxisAlignment.end,
                          color: rows[i].cess == 0 ? AppColors.ink400 : AppColors.ink900,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _cell(
    String label,
    String value, {
    CrossAxisAlignment align = CrossAxisAlignment.start,
    bool bold = false,
    Color color = AppColors.ink900,
  }) {
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.ink400,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _parse(rawData);
    if (rows.isEmpty) {
      return const EmptyStateView(
        icon: Icons.table_rows_outlined,
        title: 'No rows for selected period',
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 1040) {
          return _buildWideTable(rows);
        }
        return _buildCardList(rows);
      },
    );
  }
}

class _Gstr1Row {
  final String recipientGstin;
  final String receiverName;
  final String invoiceNo;
  final String date;
  final String pos;
  final String type;
  final double taxable;
  final double igst;
  final double cgst;
  final double sgst;
  final double cess;
  final double totalValue;

  const _Gstr1Row({
    required this.recipientGstin,
    required this.receiverName,
    required this.invoiceNo,
    required this.date,
    required this.pos,
    required this.type,
    required this.taxable,
    required this.igst,
    required this.cgst,
    required this.sgst,
    required this.cess,
    required this.totalValue,
  });
}

class _Gstr1View extends StatelessWidget {
  final dynamic rawData;
  final NumberFormat amountFormat;

  const _Gstr1View({
    required this.rawData,
    required this.amountFormat,
  });

  static String _pickText(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      final v = row[k];
      if (v != null) {
        final s = v.toString().trim();
        if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
      }
    }
    return '';
  }

  static double? _tryNumber(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    final s = v.toString().replaceAll(',', '').replaceAll('₹', '').trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return null;
    return double.tryParse(s);
  }

  static double? _pickNumber(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      if (row.containsKey(k)) {
        final parsed = _tryNumber(row[k]);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static List<Map<String, dynamic>> _extractSectionRows(dynamic raw) {
    final result = <Map<String, dynamic>>[];

    void addList(List list, {String? sectionType}) {
      for (final item in list.whereType<Map>()) {
        final m = Map<String, dynamic>.from(item);
        if (sectionType != null && (m['type'] == null || m['type'].toString().trim().isEmpty)) {
          m['_section_type'] = sectionType;
        }
        result.add(m);
      }
    }

    if (raw is List) {
      addList(raw);
      return result;
    }

    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      final root = map['data'] is Map ? Map<String, dynamic>.from(map['data'] as Map) : map;

      // Merge B2B / B2C / B2CL / B2CS sections if present.
      const sectionKeys = <({String key, String label})>[
        (key: 'b2b', label: 'B2B'),
        (key: 'b2cl', label: 'B2CL'),
        (key: 'b2cs', label: 'B2CS'),
        (key: 'b2c', label: 'B2C'),
        (key: 'cdnr', label: 'CDNR'),
        (key: 'cdnur', label: 'CDNUR'),
        (key: 'exports', label: 'EXP'),
        (key: 'exp', label: 'EXP'),
      ];
      for (final s in sectionKeys) {
        if (root[s.key] is List) {
          addList(root[s.key] as List, sectionType: s.label);
        }
      }
      if (result.isNotEmpty) return result;

      // Single list fallback.
      for (final k in const ['rows', 'invoices', 'items', 'entries', 'data', 'records', 'results']) {
        final v = root[k];
        if (v is List) {
          addList(v);
          if (result.isNotEmpty) return result;
        }
      }
      for (final v in root.values) {
        if (v is List) {
          addList(v);
          if (result.isNotEmpty) return result;
        }
      }
    }

    return result;
  }

  List<_Gstr1Row> _parse(dynamic raw) {
    final rows = _extractSectionRows(raw);
    return rows.map((row) {
      final recipientGstin = _pickText(
        row,
        const [
          'recipient_gstin',
          'gstin',
          'ctin',
          'customer_gstin',
          'party_gstin',
          'buyer_gstin',
          'gst_no',
        ],
      );
      final receiverName = _pickText(
        row,
        const [
          'receiver_name',
          'customer_name',
          'party_name',
          'buyer_name',
          'recipient_name',
          'customer',
          'party',
          'name',
        ],
      );
      final invoiceNo = _pickText(
        row,
        const [
          'invoice_no',
          'invoice_number',
          'inum',
          'doc_no',
          'voucher_no',
          'bill_no',
          'number',
          'ref_no',
        ],
      );
      final rawDate = _pickText(
        row,
        const ['date', 'invoice_date', 'idt', 'doc_date', 'voucher_date', 'txn_date'],
      );
      final date = rawDate.isEmpty ? '—' : ErpFormat.date(rawDate);

      final pos = _pickText(
        row,
        const [
          'pos',
          'place_of_supply',
          'pos_state',
          'state_code',
          'state',
        ],
      );

      final rawType = _pickText(
        row,
        const ['type', 'invoice_type', 'inv_typ', 'supply_type', 'section', '_section_type'],
      );
      final type = rawType.isEmpty ? (recipientGstin.isNotEmpty ? 'B2B' : 'B2C') : rawType;

      final taxable = _pickNumber(
            row,
            const ['taxable', 'taxable_value', 'taxable_amount', 'txval', 'subtotal'],
          ) ??
          0;
      final igst = _pickNumber(row, const ['igst', 'igst_amount', 'iamt', 'total_igst']) ?? 0;
      final cgst = _pickNumber(row, const ['cgst', 'cgst_amount', 'camt', 'total_cgst']) ?? 0;
      final sgst = _pickNumber(row, const ['sgst', 'sgst_amount', 'samt', 'total_sgst']) ?? 0;
      final cess = _pickNumber(row, const ['cess', 'cess_amount', 'csamt', 'total_cess']) ?? 0;
      final totalValue = _pickNumber(
            row,
            const ['total_value', 'invoice_value', 'grand_total', 'val', 'total_amount', 'total'],
          ) ??
          (taxable + igst + cgst + sgst + cess);

      return _Gstr1Row(
        recipientGstin: recipientGstin,
        receiverName: receiverName.isEmpty ? '—' : receiverName,
        invoiceNo: invoiceNo,
        date: date,
        pos: pos.isEmpty ? '—' : pos,
        type: type,
        taxable: taxable,
        igst: igst,
        cgst: cgst,
        sgst: sgst,
        cess: cess,
        totalValue: totalValue,
      );
    }).toList();
  }

  String _formatInr(double value) {
    final absFormatted = amountFormat.format(value.abs());
    return value < 0 ? '-₹$absFormatted' : '₹$absFormatted';
  }

  String _formatOrDash(double value) => value == 0 ? '—' : _formatInr(value);

  Widget _buildHeaderCell(String label, {TextAlign align = TextAlign.left}) {
    return Text(
      label,
      textAlign: align,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.25,
        color: AppColors.ink500,
      ),
    );
  }

  Widget _buildWideTable(List<_Gstr1Row> rows) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.borderStrong, width: 1),
              ),
            ),
            child: Row(
              children: [
                SizedBox(width: 132, child: _buildHeaderCell('RECIPIENT GSTIN')),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: _buildHeaderCell('RECEIVER NAME')),
                const SizedBox(width: 8),
                SizedBox(width: 88, child: _buildHeaderCell('INVOICE NO.')),
                const SizedBox(width: 8),
                SizedBox(width: 84, child: _buildHeaderCell('DATE')),
                const SizedBox(width: 8),
                SizedBox(width: 78, child: _buildHeaderCell('POS')),
                const SizedBox(width: 8),
                SizedBox(width: 56, child: _buildHeaderCell('TYPE')),
                const SizedBox(width: 8),
                SizedBox(width: 90, child: _buildHeaderCell('TAXABLE', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 74, child: _buildHeaderCell('IGST', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 74, child: _buildHeaderCell('CGST', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 74, child: _buildHeaderCell('SGST', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 68, child: _buildHeaderCell('CESS', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 94, child: _buildHeaderCell('TOTAL VALUE', align: TextAlign.right)),
              ],
            ),
          ),
          for (final r in rows)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.border, width: 0.8),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 132,
                    child: Text(
                      r.recipientGstin.isEmpty ? '—' : r.recipientGstin,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontFamily: r.recipientGstin.isEmpty ? null : 'monospace',
                        color: r.recipientGstin.isEmpty ? AppColors.ink400 : AppColors.ink700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: Text(
                      r.receiverName,
                      softWrap: true,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 88,
                    child: Text(
                      r.invoiceNo.isEmpty ? '—' : r.invoiceNo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: r.invoiceNo.isEmpty ? FontWeight.w400 : FontWeight.w700,
                        fontFamily: r.invoiceNo.isEmpty ? null : 'monospace',
                        color: r.invoiceNo.isEmpty ? AppColors.ink400 : AppColors.ink900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 84,
                    child: Text(
                      r.date,
                      style: const TextStyle(fontSize: 12, color: AppColors.ink900),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 78,
                    child: Text(
                      r.pos,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.ink500),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 56,
                    child: Text(
                      r.type,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 90,
                    child: Text(
                      _formatInr(r.taxable),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 74,
                    child: Text(
                      _formatOrDash(r.igst),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12,
                        color: r.igst == 0 ? AppColors.ink400 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 74,
                    child: Text(
                      _formatOrDash(r.cgst),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12,
                        color: r.cgst == 0 ? AppColors.ink400 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 74,
                    child: Text(
                      _formatOrDash(r.sgst),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12,
                        color: r.sgst == 0 ? AppColors.ink400 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 68,
                    child: Text(
                      _formatOrDash(r.cess),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12,
                        color: r.cess == 0 ? AppColors.ink400 : AppColors.ink900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 94,
                    child: Text(
                      _formatInr(r.totalValue),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCardList(List<_Gstr1Row> rows) {
    return Column(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: rows[i].date,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink500,
                                ),
                              ),
                              if (rows[i].invoiceNo.isNotEmpty) ...[
                                const TextSpan(
                                  text: '  ·  ',
                                  style: TextStyle(color: AppColors.ink400),
                                ),
                                TextSpan(
                                  text: rows[i].invoiceNo,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'monospace',
                                    color: AppColors.ink900,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          rows[i].type,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'RECEIVER NAME',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink400,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    rows[i].receiverName,
                    softWrap: true,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(
                                text: 'GSTIN: ',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink400,
                                ),
                              ),
                              TextSpan(
                                text: rows[i].recipientGstin.isEmpty
                                    ? '—'
                                    : rows[i].recipientGstin,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontFamily:
                                      rows[i].recipientGstin.isEmpty ? null : 'monospace',
                                  color: rows[i].recipientGstin.isEmpty
                                      ? AppColors.ink400
                                      : AppColors.ink700,
                                ),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'POS: ${rows[i].pos}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.only(top: 9),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: AppColors.border, width: 0.8),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _cell('TAXABLE', _formatInr(rows[i].taxable)),
                        ),
                        Expanded(
                          child: _cell(
                            'TOTAL VALUE',
                            _formatInr(rows[i].totalValue),
                            align: CrossAxisAlignment.end,
                            bold: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _cell(
                          'IGST',
                          _formatOrDash(rows[i].igst),
                          color: rows[i].igst == 0 ? AppColors.ink400 : AppColors.ink900,
                        ),
                      ),
                      Expanded(
                        child: _cell(
                          'CGST',
                          _formatOrDash(rows[i].cgst),
                          align: CrossAxisAlignment.center,
                          color: rows[i].cgst == 0 ? AppColors.ink400 : AppColors.ink900,
                        ),
                      ),
                      Expanded(
                        child: _cell(
                          'SGST',
                          _formatOrDash(rows[i].sgst),
                          align: CrossAxisAlignment.center,
                          color: rows[i].sgst == 0 ? AppColors.ink400 : AppColors.ink900,
                        ),
                      ),
                      Expanded(
                        child: _cell(
                          'CESS',
                          _formatOrDash(rows[i].cess),
                          align: CrossAxisAlignment.end,
                          color: rows[i].cess == 0 ? AppColors.ink400 : AppColors.ink900,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _cell(
    String label,
    String value, {
    CrossAxisAlignment align = CrossAxisAlignment.start,
    bool bold = false,
    Color color = AppColors.ink900,
  }) {
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.ink400,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _parse(rawData);
    if (rows.isEmpty) {
      return const EmptyStateView(
        icon: Icons.table_rows_outlined,
        title: 'No rows for selected period',
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 1080) {
          return _buildWideTable(rows);
        }
        return _buildCardList(rows);
      },
    );
  }
}

class _GsmRow {
  final String item;
  final String status;
  final double opening;
  final double inward;
  final double outward;
  final double closing;
  final double avgRate;
  final double value;
  final String ledger;

  const _GsmRow({
    required this.item,
    required this.status,
    required this.opening,
    required this.inward,
    required this.outward,
    required this.closing,
    required this.avgRate,
    required this.value,
    required this.ledger,
  });
}

class _GodownStockMatrixView extends StatelessWidget {
  final dynamic rawData;
  final NumberFormat amountFormat;

  const _GodownStockMatrixView({
    required this.rawData,
    required this.amountFormat,
  });

  static String _pickText(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      final v = row[k];
      if (v != null) {
        final s = v.toString().trim();
        if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
      }
    }
    return '';
  }

  static double? _tryNumber(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    final s = v.toString().replaceAll(',', '').replaceAll('₹', '').trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return null;
    return double.tryParse(s);
  }

  static double? _pickNumber(Map<String, dynamic> row, List<String> keys) {
    for (final k in keys) {
      if (row.containsKey(k)) {
        final parsed = _tryNumber(row[k]);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static List<Map<String, dynamic>> _extractRows(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      for (final k in const [
        'rows',
        'data',
        'items',
        'stock',
        'matrix',
        'entries',
        'records',
        'results',
      ]) {
        final v = map[k];
        if (v is List) {
          final rows =
              v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          if (rows.isNotEmpty) return rows;
        }
        if (v is Map) {
          final nested = _extractRows(v);
          if (nested.isNotEmpty) return nested;
        }
      }
      for (final v in map.values) {
        if (v is List) {
          final rows =
              v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          if (rows.isNotEmpty) return rows;
        }
      }
    }
    return const [];
  }

  List<_GsmRow> _parse(dynamic raw) {
    final rows = _extractRows(raw);
    return rows.map((row) {
      final item = _pickText(
        row,
        const [
          'item_name',
          'item',
          'product_name',
          'product',
          'name',
          'sku_name',
          'title',
        ],
      );
      final opening = _pickNumber(
            row,
            const [
              'opening_quantity',
              'opening',
              'opening_qty',
              'opening_stock',
              'op_qty',
            ],
          ) ??
          0;
      final inward = _pickNumber(
            row,
            const [
              'inward_quantity',
              'inward',
              'inward_qty',
              'in_qty',
              'stock_in',
              'qty_in',
            ],
          ) ??
          0;
      final outward = _pickNumber(
            row,
            const [
              'outward_quantity',
              'outward',
              'outward_qty',
              'out_qty',
              'stock_out',
              'qty_out',
            ],
          ) ??
          0;
      final closing = _pickNumber(
            row,
            const [
              'closing_quantity',
              'closing',
              'closing_qty',
              'closing_stock',
              'cl_qty',
              'balance_qty',
              'available_qty',
              'stock_qty',
              'qty',
            ],
          ) ??
          (opening + inward - outward);
      final avgRate = _pickNumber(
            row,
            const [
              'avg_rate',
              'average_rate',
              'unit_cost',
              'cost_rate',
              'rate',
              'valuation_rate',
            ],
          ) ??
          0;
      final value = _pickNumber(
            row,
            const [
              'value',
              'stock_value',
              'closing_value',
              'valuation',
              'total_value',
              'amount',
            ],
          ) ??
          (closing * avgRate);
      final rawStatus = _pickText(row, const ['status', 'stock_status', 'state']);
      final status = rawStatus.isNotEmpty
          ? rawStatus
          : (closing <= 0 ? 'out_of_stock' : 'in_stock');
      final ledger = _pickText(
        row,
        const [
          'ledger',
          'ledger_name',
          'account_name',
          'inventory_ledger',
          'godown_name',
          'godown',
          'warehouse_name',
        ],
      );

      return _GsmRow(
        item: item.isEmpty ? '—' : item,
        status: status,
        opening: opening,
        inward: inward,
        outward: outward,
        closing: closing,
        avgRate: avgRate,
        value: value,
        ledger: ledger.isEmpty ? '—' : ledger,
      );
    }).toList();
  }

  String _formatInr(double value) {
    final absFormatted = amountFormat.format(value.abs());
    return value < 0 ? '-₹$absFormatted' : '₹$absFormatted';
  }

  Widget _buildHeaderCell(String label, {TextAlign align = TextAlign.left}) {
    return Text(
      label,
      textAlign: align,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
        color: AppColors.ink500,
      ),
    );
  }

  Widget _buildWideTable(List<_GsmRow> rows) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.borderStrong, width: 1),
              ),
            ),
            child: Row(
              children: [
                Expanded(flex: 3, child: _buildHeaderCell('ITEM')),
                const SizedBox(width: 8),
                SizedBox(width: 96, child: _buildHeaderCell('STATUS', align: TextAlign.center)),
                const SizedBox(width: 8),
                SizedBox(width: 72, child: _buildHeaderCell('OPENING', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 70, child: _buildHeaderCell('INWARD', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 74, child: _buildHeaderCell('OUTWARD', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 72, child: _buildHeaderCell('CLOSING', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 92, child: _buildHeaderCell('AVG RATE', align: TextAlign.right)),
                const SizedBox(width: 8),
                SizedBox(width: 100, child: _buildHeaderCell('VALUE', align: TextAlign.right)),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: _buildHeaderCell('LEDGER')),
              ],
            ),
          ),
          for (final r in rows)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.border, width: 0.8),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      r.item,
                      softWrap: true,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 96,
                    child: Center(child: StatusBadge(status: r.status)),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 72,
                    child: Text(
                      ErpFormat.number(r.opening),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.ink700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 70,
                    child: Text(
                      ErpFormat.number(r.inward),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.emerald600,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 74,
                    child: Text(
                      ErpFormat.number(r.outward),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.rose600,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 72,
                    child: Text(
                      ErpFormat.number(r.closing),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 92,
                    child: Text(
                      _formatInr(r.avgRate),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.ink700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 100,
                    child: Text(
                      _formatInr(r.value),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: Text(
                      r.ledger,
                      softWrap: true,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.ink500),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCardList(List<_GsmRow> rows) {
    return Column(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'ITEM',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink400,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              rows[i].item,
                              softWrap: true,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge(status: rows[i].status),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(
                          text: 'LEDGER: ',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink400,
                          ),
                        ),
                        TextSpan(
                          text: rows[i].ledger,
                          style: const TextStyle(fontSize: 12.5, color: AppColors.ink700),
                        ),
                      ],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.only(top: 9),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: AppColors.border, width: 0.8),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _cell('OPENING', ErpFormat.number(rows[i].opening)),
                        ),
                        Expanded(
                          child: _cell(
                            'INWARD',
                            ErpFormat.number(rows[i].inward),
                            align: CrossAxisAlignment.center,
                            color: AppColors.emerald600,
                          ),
                        ),
                        Expanded(
                          child: _cell(
                            'OUTWARD',
                            ErpFormat.number(rows[i].outward),
                            align: CrossAxisAlignment.center,
                            color: AppColors.rose600,
                          ),
                        ),
                        Expanded(
                          child: _cell(
                            'CLOSING',
                            ErpFormat.number(rows[i].closing),
                            align: CrossAxisAlignment.end,
                            bold: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _cell('AVG RATE', _formatInr(rows[i].avgRate)),
                      ),
                      Expanded(
                        child: _cell(
                          'VALUE',
                          _formatInr(rows[i].value),
                          align: CrossAxisAlignment.end,
                          bold: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _cell(
    String label,
    String value, {
    CrossAxisAlignment align = CrossAxisAlignment.start,
    bool bold = false,
    Color color = AppColors.ink900,
  }) {
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.ink400,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _parse(rawData);
    if (rows.isEmpty) {
      return const EmptyStateView(
        icon: Icons.table_rows_outlined,
        title: 'No rows for selected period',
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 960) {
          return _buildWideTable(rows);
        }
        return _buildCardList(rows);
      },
    );
  }
}
