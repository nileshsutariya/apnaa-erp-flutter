import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/a4_pdf_builder.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../services/erp_services.dart';
import '../../widgets/ui_kit.dart';
import 'sales_invoice_form_screen.dart';

class SalesInvoicesScreen extends ConsumerStatefulWidget {
  const SalesInvoicesScreen({super.key});

  @override
  ConsumerState<SalesInvoicesScreen> createState() =>
      _SalesInvoicesScreenState();
}

class _SalesInvoicesScreenState extends ConsumerState<SalesInvoicesScreen> {
  List<Map<String, dynamic>> _rows = const [];
  bool _loading = true;
  String _statusFilter = 'all';
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final rows = await ErpServices.list('/sales-invoices', params: {
        if (_statusFilter != 'all') 'status': _statusFilter,
        if (_search.isNotEmpty) 'search': _search,
      });
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showErpSnack(context, apiErrorMessage(e), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final statuses = [
      'all',
      'draft',
      'posted',
      'partially_paid',
      'paid',
      'cancelled',
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Sales Invoices')),
      floatingActionButton: auth.can('sales_invoice.create')
          ? FloatingActionButton.extended(
              onPressed: () async {
                final created = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const SalesInvoiceFormScreen()),
                );
                if (created == true) _load();
              },
              icon: const Icon(Icons.add),
              label: const Text('New Invoice'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search invoice # or customer…',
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
            child: _InvoiceStatusTabs(
              statuses: statuses,
              selected: _statusFilter,
              onChanged: (s) {
                if (_statusFilter == s) return;
                setState(() => _statusFilter = s);
                _load();
              },
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _rows.isEmpty
                    ? EmptyStateView(
                        icon: Icons.receipt_long_outlined,
                        title: 'No sales invoices yet',
                        actionLabel: auth.can('sales_invoice.create')
                            ? 'Create Sales Invoice'
                            : null,
                        onAction: auth.can('sales_invoice.create')
                            ? () async {
                                final ok = await Navigator.push<bool>(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const SalesInvoiceFormScreen()),
                                );
                                if (ok == true) _load();
                              }
                            : null,
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 88),
                          itemCount: _rows.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final r = _rows[i];
                            final partyName = r['party']?['name']?.toString() ??
                                r['party_name']?.toString() ??
                                'Customer';
                            return Card(
                              child: ListTile(
                                onTap: () async {
                                  final changed = await Navigator.push<bool>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => SalesInvoiceDetailScreen(
                                        id: r['id'].toString(),
                                      ),
                                    ),
                                  );
                                  if (changed == true) _load();
                                },
                                title: Row(
                                  children: [
                                    Text(
                                      r['doc_no']?.toString() ?? '—',
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      ErpFormat.currency(
                                        ErpFormat.toDouble(r['grand_total']),
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontFeatures: [
                                          FontFeature.tabularFigures()
                                        ],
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
                                          '$partyName • ${ErpFormat.date(r['doc_date']?.toString())}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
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

class _InvoiceStatusTabs extends StatelessWidget {
  final List<String> statuses;
  final String selected;
  final ValueChanged<String> onChanged;

  const _InvoiceStatusTabs({
    required this.statuses,
    required this.selected,
    required this.onChanged,
  });

  IconData _iconFor(String status) {
    switch (status) {
      case 'all':
        return Icons.receipt_long_outlined;
      case 'draft':
        return Icons.edit_note_rounded;
      case 'posted':
        return Icons.task_alt_rounded;
      case 'partially_paid':
        return Icons.timelapse_rounded;
      case 'paid':
        return Icons.check_circle_outline_rounded;
      case 'cancelled':
        return Icons.cancel_outlined;
      default:
        return Icons.label_outline_rounded;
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
          children: statuses.map((s) {
            final isSelected = selected == s;
            final label = ErpFormat.titleize(s);
            final fg = isSelected ? scheme.primary : scheme.onSurfaceVariant;

            return Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Semantics(
                button: true,
                selected: isSelected,
                label: '$label invoices filter',
                child: ExcludeSemantics(
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => onChanged(s),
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
                            Icon(_iconFor(s), size: 15, color: fg),
                            const SizedBox(width: 6),
                            Text(
                              label,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontSize: 12.5,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: fg,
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

class SalesInvoiceDetailScreen extends ConsumerStatefulWidget {
  final String id;
  const SalesInvoiceDetailScreen({super.key, required this.id});

  @override
  ConsumerState<SalesInvoiceDetailScreen> createState() =>
      _SalesInvoiceDetailScreenState();
}

class _SalesInvoiceDetailScreenState
    extends ConsumerState<SalesInvoiceDetailScreen> {
  Map<String, dynamic>? _doc;
  bool _loading = true;
  bool _busy = false;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final doc = await ErpServices.get('/sales-invoices/${widget.id}');
      if (!mounted) return;
      setState(() {
        _doc = doc;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showErpSnack(context, apiErrorMessage(e), isError: true);
    }
  }

  Future<void> _action(
    String path,
    String successMsg, {
    Map<String, dynamic>? payload,
    String? confirmTitle,
    String? confirmMsg,
    bool popAfter = false,
  }) async {
    if (confirmTitle != null) {
      final ok = await showConfirmDialog(
        context,
        title: confirmTitle,
        message: confirmMsg ?? '',
        confirmLabel: 'Proceed',
      );
      if (!ok) return;
    }
    setState(() => _busy = true);
    try {
      await ErpServices.post(path, payload);
      _dirty = true;
      if (popAfter && mounted) {
        Navigator.pop(context, true);
        return;
      }
      await _load();
      if (mounted) showErpSnack(context, successMsg);
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final status = _doc?['status']?.toString() ?? 'draft';
    final isDraft = status == 'draft';
    final isPosted = ['posted', 'partially_paid', 'paid'].contains(status);
    final items = (_doc?['items'] is List) ? _doc!['items'] as List : const [];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _dirty);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_doc?['doc_no']?.toString() ?? 'Sales Invoice'),
          actions: [
            if (_doc != null)
              IconButton(
                tooltip: 'Print / Share A4 PDF',
                icon: const Icon(Icons.print_outlined),
                onPressed: () => A4PdfBuilder.printDocument(
                  title: 'Tax Invoice',
                  doc: _doc!,
                  company: auth.activeCompany,
                ),
              ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _doc == null
                ? const EmptyStateView(
                    icon: Icons.error_outline,
                    title: 'Invoice not found',
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Row(
                        children: [
                          StatusBadge(status: status),
                          const Spacer(),
                          Text(
                            ErpFormat.currency(
                              ErpFormat.toDouble(_doc!['grand_total']),
                            ),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DetailInfoCard(
                        title: 'INVOICE DETAILS',
                        rows: [
                          (
                            label: 'Customer',
                            value: _doc!['party']?['name']?.toString() ?? '—',
                          ),
                          (
                            label: 'Date',
                            value: ErpFormat.date(_doc!['doc_date']?.toString()),
                          ),
                          (
                            label: 'Godown',
                            value: _doc!['godown']?['name']?.toString() ?? '—',
                          ),
                          (
                            label: 'Outstanding',
                            value: ErpFormat.currency(
                              ErpFormat.toDouble(_doc!['outstanding_amount']),
                            ),
                          ),
                          if ((_doc!['irn']?.toString() ?? '').isNotEmpty)
                            (label: 'e-Invoice IRN', value: _doc!['irn'].toString()),
                          if ((_doc!['eway_bill_no']?.toString() ?? '').isNotEmpty)
                            (
                              label: 'e-Way Bill',
                              value: _doc!['eway_bill_no'].toString()
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'LINE ITEMS (${items.length})',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              for (final l in items) ...[
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              l['item']?['name']?.toString() ?? 'Item',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            Text(
                                              '${l['quantity']} ${l['unit']?['symbol'] ?? ''} × ${ErpFormat.currency(ErpFormat.toDouble(l['rate']))} (GST ${l['gst_rate'] ?? 0}%)',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AppColors.ink500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        ErpFormat.currency(
                                          ErpFormat.toDouble(
                                            l['total_amount'] ?? l['line_total'],
                                          ),
                                        ),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Divider(),
                              ],
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Grand Total',
                                      style: TextStyle(fontWeight: FontWeight.w700)),
                                  Text(
                                    ErpFormat.currency(
                                      ErpFormat.toDouble(_doc!['grand_total']),
                                    ),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (isDraft) ...[
                        Row(
                          children: [
                            if (auth.can('sales_invoice.edit'))
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _busy
                                      ? null
                                      : () async {
                                          final ok = await Navigator.push<bool>(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  SalesInvoiceFormScreen(
                                                existing: _doc,
                                              ),
                                            ),
                                          );
                                          if (ok == true) {
                                            _dirty = true;
                                            _load();
                                          }
                                        },
                                  icon: const Icon(Icons.edit_outlined, size: 18),
                                  label: const Text('Edit'),
                                ),
                              ),
                            if (auth.can('sales_invoice.delete')) ...[
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.rose600,
                                  ),
                                  onPressed: _busy
                                      ? null
                                      : () async {
                                          final ok = await showConfirmDialog(
                                            context,
                                            title: 'Delete Draft Invoice',
                                            message:
                                                'Delete ${_doc!['doc_no']}?',
                                            confirmLabel: 'Delete',
                                            isDestructive: true,
                                          );
                                          if (!ok) return;
                                          setState(() => _busy = true);
                                          try {
                                            await ErpServices.delete(
                                                '/sales-invoices/${widget.id}');
                                            if (mounted) {
                                              Navigator.pop(context, true);
                                            }
                                          } catch (e) {
                                            if (mounted) {
                                              showErpSnack(
                                                context,
                                                apiErrorMessage(e),
                                                isError: true,
                                              );
                                            }
                                          } finally {
                                            if (mounted) {
                                              setState(() => _busy = false);
                                            }
                                          }
                                        },
                                  icon: const Icon(Icons.delete_outline, size: 18),
                                  label: const Text('Delete'),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (auth.can('sales_invoice.post')) ...[
                          const SizedBox(height: 10),
                          ElevatedButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _action(
                                      '/sales-invoices/${widget.id}/post',
                                      'Sales invoice posted!',
                                      confirmTitle: 'Post Sales Invoice',
                                      confirmMsg:
                                          'Posting creates accounting journal entries and deducts stock.',
                                    ),
                            icon: const Icon(Icons.check_circle_outline),
                            label: const Text('Post Invoice'),
                          ),
                        ],
                      ],
                      if (isPosted) ...[
                        if (auth.can('sales_invoice.post')) ...[
                          Row(
                            children: [
                              if ((_doc!['irn']?.toString() ?? '').isEmpty)
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: _busy
                                        ? null
                                        : () => _action(
                                              '/sales-invoices/${widget.id}/generate-irn',
                                              'e-Invoice IRN generated.',
                                            ),
                                    child: const Text('Generate IRN'),
                                  ),
                                ),
                              if ((_doc!['eway_bill_no']?.toString() ?? '')
                                  .isEmpty) ...[
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: _busy
                                        ? null
                                        : () => _action(
                                              '/sales-invoices/${widget.id}/generate-eway-bill',
                                              'e-Way Bill generated.',
                                              payload: {'distance': 50},
                                            ),
                                    child: const Text('e-Way Bill'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                        if (auth.can('sales_invoice.cancel')) ...[
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.rose600,
                            ),
                            onPressed: _busy
                                ? null
                                : () async {
                                    final reason = await showReasonDialog(
                                      context,
                                      title: 'Cancel Invoice',
                                      hint: 'Cancellation reason *',
                                    );
                                    if (reason == null) return;
                                    await _action(
                                      '/sales-invoices/${widget.id}/cancel',
                                      'Invoice cancelled and reversed.',
                                      payload: {'reason': reason},
                                    );
                                  },
                            icon: const Icon(Icons.cancel_outlined, size: 18),
                            label: const Text('Cancel Invoice'),
                          ),
                        ],
                      ],
                    ],
                  ),
      ),
    );
  }
}
