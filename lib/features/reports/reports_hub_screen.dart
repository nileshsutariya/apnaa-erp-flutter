import 'package:flutter/material.dart';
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
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: cats.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ChoiceChip(
                label: Text(cats[i]),
                selected: _cat == cats[i],
                onSelected: (_) => setState(() => _cat = cats[i]),
              ),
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

class _ReportViewerScreen extends StatefulWidget {
  final String title;
  final String endpoint;
  const _ReportViewerScreen({required this.title, required this.endpoint});

  @override
  State<_ReportViewerScreen> createState() => _ReportViewerScreenState();
}

class _ReportViewerScreenState extends State<_ReportViewerScreen> {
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

  @override
  Widget build(BuildContext context) {
    final rows = _extractRows(_data);
    final summaryMap = (_data is Map) ? Map<String, dynamic>.from(_data as Map) : null;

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
