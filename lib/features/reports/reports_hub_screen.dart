import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_client.dart';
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ErpServices.report(widget.endpoint);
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
