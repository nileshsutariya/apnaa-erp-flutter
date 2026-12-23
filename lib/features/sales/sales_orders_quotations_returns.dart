import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/a4_pdf_builder.dart';
import '../../core/utils/formatters.dart';
import '../../core/validators/erp_validators.dart';
import '../../providers/auth_provider.dart';
import '../../services/erp_services.dart';
import '../../services/master_pickers.dart';
import '../../widgets/async_picker_field.dart';
import '../../widgets/line_items_editor.dart';
import '../../widgets/quick_create_sheets.dart';
import '../../widgets/ui_kit.dart';
import 'delivery_challans_screen.dart';
import 'sales_invoice_form_screen.dart';
import 'sales_invoices_screen.dart';
import 'sales_order_pdf_builder.dart';

class SalesHubScreen extends ConsumerWidget {
  const SalesHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final cards = [
      if (auth.can('sales_invoice.view'))
        (
          title: 'Sales Invoices',
          subtitle: 'GST Billing, e-Invoice IRN, e-Way Bill & Payments',
          icon: Icons.receipt_long_outlined,
          color: AppColors.primary,
          bg: AppColors.primarySoft,
          page: const SalesInvoicesScreen(),
        ),
      if (auth.can('delivery_challan.view'))
        (
          title: 'Delivery Challans',
          subtitle: 'Pre-invoice dispatch with In-Stock Serial selection',
          icon: Icons.local_shipping_outlined,
          color: AppColors.emerald600,
          bg: AppColors.emerald50,
          page: const DeliveryChallansScreen(),
        ),
      if (auth.can('sales_order.view'))
        (
          title: 'Sales Orders',
          subtitle: 'Confirm orders & convert to Sales Invoice',
          icon: Icons.shopping_cart_outlined,
          color: AppColors.indigo600,
          bg: AppColors.indigo50,
          page: const SalesOrdersScreen(),
        ),
      if (auth.can('sales_quotation.view'))
        (
          title: 'Sales Quotations',
          subtitle: 'Create estimates & convert to Sales Order',
          icon: Icons.request_quote_outlined,
          color: AppColors.amber700,
          bg: AppColors.amber50,
          page: const SalesQuotationsScreen(),
        ),
      if (auth.can('sales_return.view'))
        (
          title: 'Sales Returns (Credit Notes)',
          subtitle: 'Prefill from Invoice, inward batch/serial return',
          icon: Icons.assignment_return_outlined,
          color: AppColors.rose600,
          bg: AppColors.rose50,
          page: const SalesReturnsScreen(),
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

// ==================== SALES QUOTATIONS ====================

class SalesQuotationsScreen extends ConsumerStatefulWidget {
  const SalesQuotationsScreen({super.key});

  @override
  ConsumerState<SalesQuotationsScreen> createState() =>
      _SalesQuotationsScreenState();
}

class _SalesQuotationsScreenState extends ConsumerState<SalesQuotationsScreen> {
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
      final rows = await ErpServices.list('/sales-quotations');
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
      appBar: AppBar(title: const Text('Sales Quotations')),
      floatingActionButton: auth.can('sales_quotation.create')
          ? FloatingActionButton.extended(
              onPressed: () async {
                final ok = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const _SimpleSalesDocForm(
                      endpoint: '/sales-quotations',
                      voucherType: 'sales_quotation',
                      title: 'Sales Quotation',
                    ),
                  ),
                );
                if (ok == true) _load();
              },
              icon: const Icon(Icons.add),
              label: const Text('New Quotation'),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? const EmptyStateView(
                  icon: Icons.request_quote_outlined,
                  title: 'No quotations yet',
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
                          onTap: () => _openQuotationDetail(r['id'].toString()),
                          title: Row(
                            children: [
                              Text(r['doc_no']?.toString() ?? '—',
                                  style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.w700)),
                              const Spacer(),
                              Text(
                                ErpFormat.currency(
                                    ErpFormat.toDouble(r['grand_total'])),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                          subtitle: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${r['party']?['name'] ?? 'Customer'} • ${ErpFormat.date(r['doc_date']?.toString())}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              StatusBadge(
                                  status: r['status']?.toString() ?? 'draft'),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  Future<void> _openQuotationDetail(String id) async {
    try {
      final doc = await ErpServices.get('/sales-quotations/$id');
      if (!mounted) return;
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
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
                  IconButton(
                    icon: const Icon(Icons.print_outlined),
                    onPressed: () => A4PdfBuilder.printDocument(
                      title: 'Sales Quotation',
                      doc: doc,
                      company: ref.read(authProvider).activeCompany,
                    ),
                  ),
                  StatusBadge(status: doc['status']?.toString() ?? 'draft'),
                ],
              ),
              const SizedBox(height: 10),
              Text('Customer: ${doc['party']?['name'] ?? '—'}'),
              Text('Total: ${ErpFormat.currency(ErpFormat.toDouble(doc['grand_total']))}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              if (doc['status'] == 'draft')
                ElevatedButton(
                  onPressed: () async {
                    try {
                      await ErpServices.post('/sales-quotations/$id/send');
                      if (ctx.mounted) Navigator.pop(ctx);
                      _load();
                      if (mounted) showErpSnack(context, 'Quotation sent.');
                    } catch (e) {
                      if (mounted) {
                        showErpSnack(context, apiErrorMessage(e), isError: true);
                      }
                    }
                  },
                  child: const Text('Mark as Sent'),
                ),
              if (doc['status'] == 'draft' || doc['status'] == 'sent') ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    try {
                      await ErpServices.post(
                          '/sales-quotations/$id/convert-to-order');
                      if (ctx.mounted) Navigator.pop(ctx);
                      _load();
                      if (mounted) {
                        showErpSnack(context, 'Converted to Sales Order!');
                      }
                    } catch (e) {
                      if (mounted) {
                        showErpSnack(context, apiErrorMessage(e), isError: true);
                      }
                    }
                  },
                  child: const Text('Convert to Sales Order'),
                ),
              ],
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    }
  }
}

// ==================== SALES ORDERS ====================

class SalesOrdersScreen extends ConsumerStatefulWidget {
  const SalesOrdersScreen({super.key});

  @override
  ConsumerState<SalesOrdersScreen> createState() => _SalesOrdersScreenState();
}

class _SalesOrdersScreenState extends ConsumerState<SalesOrdersScreen> {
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
      final rows = await ErpServices.list('/sales-orders');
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
      appBar: AppBar(title: const Text('Sales Orders')),
      floatingActionButton: auth.can('sales_order.create')
          ? FloatingActionButton.extended(
              onPressed: () async {
                final ok = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const _SimpleSalesDocForm(
                      endpoint: '/sales-orders',
                      voucherType: 'sales_order',
                      title: 'Sales Order',
                    ),
                  ),
                );
                if (ok == true) _load();
              },
              icon: const Icon(Icons.add),
              label: const Text('New Order'),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? const EmptyStateView(
                  icon: Icons.shopping_cart_outlined,
                  title: 'No sales orders yet',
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
                          onTap: () => _openOrderDetail(r['id'].toString()),
                          title: Row(
                            children: [
                              Text(r['doc_no']?.toString() ?? '—',
                                  style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.w700)),
                              const Spacer(),
                              Text(
                                ErpFormat.currency(
                                    ErpFormat.toDouble(r['grand_total'])),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                          subtitle: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${r['party']?['name'] ?? 'Customer'} • ${ErpFormat.date(r['doc_date']?.toString())}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              StatusBadge(
                                  status: r['status']?.toString() ?? 'draft'),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  Future<void> _openOrderDetail(String id) async {
    try {
      final doc = await ErpServices.get('/sales-orders/$id');
      if (!mounted) return;
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) {
          bool printing = false;
          return StatefulBuilder(
            builder: (ctx, setSheetState) => Padding(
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
                      IconButton(
                        tooltip: 'Print Sales Order',
                        icon: printing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.print_outlined),
                        onPressed: printing
                            ? null
                            : () async {
                                setSheetState(() => printing = true);
                                try {
                                  await SalesOrderPdfBuilder.printSalesOrder(
                                    doc: doc,
                                    company:
                                        ref.read(authProvider).activeCompany,
                                  );
                                } catch (e) {
                                  if (mounted) {
                                    showErpSnack(
                                      context,
                                      'Failed to generate PDF: $e',
                                      isError: true,
                                    );
                                  }
                                } finally {
                                  if (ctx.mounted) {
                                    setSheetState(() => printing = false);
                                  }
                                }
                              },
                      ),
                      StatusBadge(status: doc['status']?.toString() ?? 'draft'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Customer: ${doc['party']?['name'] ?? '—'}'),
                  Text(
                      'Total: ${ErpFormat.currency(ErpFormat.toDouble(doc['grand_total']))}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 16),
                  if (doc['status'] == 'draft')
                    ElevatedButton(
                      onPressed: () async {
                        try {
                          await ErpServices.post('/sales-orders/$id/confirm');
                          if (ctx.mounted) Navigator.pop(ctx);
                          _load();
                          if (mounted) {
                            showErpSnack(context, 'Sales order confirmed.');
                          }
                        } catch (e) {
                          if (mounted) {
                            showErpSnack(context, apiErrorMessage(e),
                                isError: true);
                          }
                        }
                      },
                      child: const Text('Confirm Order'),
                    ),
                  if (doc['status'] == 'confirmed') ...[
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () async {
                        try {
                          final prefill = await ErpServices.get(
                              '/sales-orders/$id/prefill-invoice');
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (!mounted) return;
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  SalesInvoiceFormScreen(prefill: prefill),
                            ),
                          );
                          _load();
                        } catch (e) {
                          if (mounted) {
                            showErpSnack(context, apiErrorMessage(e),
                                isError: true);
                          }
                        }
                      },
                      child: const Text('Convert to Sales Invoice'),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
    } catch (e) {
      if (mounted) showErpSnack(context, apiErrorMessage(e), isError: true);
    }
  }
}

class _SimpleSalesDocForm extends ConsumerStatefulWidget {
  final String endpoint;
  final String voucherType;
  final String title;
  const _SimpleSalesDocForm({
    required this.endpoint,
    required this.voucherType,
    required this.title,
  });

  @override
  ConsumerState<_SimpleSalesDocForm> createState() =>
      _SimpleSalesDocFormState();
}

class _SimpleSalesDocFormState extends ConsumerState<_SimpleSalesDocForm> {
  final _formKey = GlobalKey<FormState>();
  List<Map<String, dynamic>> _seriesList = const [];
  String _seriesId = '';
  late String _docDate;
  String _partyId = '';
  String _partyLabel = '';
  final List<LineDraft> _lines = [LineDraft()];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _docDate = ref.read(authProvider).defaultDocDate;
    ErpServices.list('/voucher-series',
            params: {'voucher_type': widget.voucherType})
        .then((s) {
      if (!mounted) return;
      setState(() {
        _seriesList = s;
        if (s.isNotEmpty) {
          _seriesId = (s.firstWhere((e) => e['is_default'] == true,
                  orElse: () => s.first))['id']
              .toString();
        }
      });
    }).catchError((_) {});
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = ref.read(authProvider);
    final fy = auth.activeFinancialYear;
    final dateErr = ErpValidators.validateDocDateInFy(
      docDate: _docDate,
      fyStartIso: fy?['start_date']?.toString(),
      fyEndIso: fy?['end_date']?.toString(),
    );
    if (dateErr != null) {
      showErpSnack(context, dateErr, isError: true);
      return;
    }
    final active = _lines.where((l) => l.itemId.isNotEmpty).toList();
    final lineErr = ErpValidators.validateDocumentLines(
      active.map((l) => l.toValidatorInput()).toList(),
      requireRate: true,
      requireSerials: false,
    );
    if (lineErr != null) {
      showErpSnack(context, lineErr, isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await ErpServices.post(widget.endpoint, {
        'voucher_series_id': _seriesId,
        'doc_date': _docDate,
        'party_id': _partyId,
        'financial_year_id': auth.activeFinancialYearId,
        'items': active.map((l) => l.toPayload(includePricing: true)).toList(),
      });
      if (mounted) {
        showErpSnack(context, '${widget.title} created.');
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
    return Scaffold(
      appBar: AppBar(title: Text('New ${widget.title}')),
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
                      value: _seriesList.any((s) => s['id'].toString() == _seriesId)
                          ? _seriesId
                          : null,
                      decoration: const InputDecoration(labelText: 'Voucher Series *'),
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
                      label: 'Date *',
                      value: _docDate,
                      minDate: ErpFormat.toLocalYmd(fy?['start_date']?.toString()),
                      maxDate: ErpFormat.toLocalYmd(fy?['end_date']?.toString()),
                      onChanged: (d) => setState(() => _docDate = d),
                    ),
                    const SizedBox(height: 12),
                    AsyncPickerField(
                      label: 'Customer *',
                      valueId: _partyId,
                      valueLabel: _partyLabel,
                      fetchOptions: MasterPickers.customers,
                      quickCreateLabel: 'New Customer',
                      onQuickCreate: () =>
                          QuickCreateSheets.party(context, defaultType: 'customer'),
                      onSelected: (opt) => setState(() {
                        _partyId = opt.id;
                        _partyLabel = opt.label;
                      }),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            LineItemsEditor(
              lines: _lines,
              mode: 'order',
              showBatchAndSerial: false,
              onChanged: () => setState(() {}),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: ElevatedButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save ${widget.title}'),
          ),
        ),
      ),
    );
  }
}

// ==================== SALES RETURNS (CREDIT NOTES) ====================

class SalesReturnsScreen extends ConsumerStatefulWidget {
  const SalesReturnsScreen({super.key});

  @override
  ConsumerState<SalesReturnsScreen> createState() => _SalesReturnsScreenState();
}

class _SalesReturnsScreenState extends ConsumerState<SalesReturnsScreen> {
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
      final rows = await ErpServices.list('/sales-returns');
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
      appBar: AppBar(title: const Text('Sales Returns (Credit Notes)')),
      floatingActionButton: auth.can('sales_return.create')
          ? FloatingActionButton.extended(
              onPressed: () async {
                final ok = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const SalesReturnFormScreen()),
                );
                if (ok == true) _load();
              },
              icon: const Icon(Icons.add),
              label: const Text('New Credit Note'),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? const EmptyStateView(
                  icon: Icons.assignment_return_outlined,
                  title: 'No sales returns yet',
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
                          onTap: () => _openDetail(r['id'].toString()),
                          title: Row(
                            children: [
                              Text(r['doc_no']?.toString() ?? '—',
                                  style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.w700)),
                              const Spacer(),
                              Text(
                                ErpFormat.currency(
                                    ErpFormat.toDouble(r['grand_total'])),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                          subtitle: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${r['party']?['name'] ?? 'Customer'} • ${ErpFormat.date(r['doc_date']?.toString())}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              StatusBadge(
                                  status: r['status']?.toString() ?? 'draft'),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  Future<void> _openDetail(String id) async {
    try {
      final doc = await ErpServices.get('/sales-returns/$id');
      if (!mounted) return;
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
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
                  IconButton(
                    icon: const Icon(Icons.print_outlined),
                    onPressed: () => A4PdfBuilder.printDocument(
                      title: 'Credit Note',
                      doc: doc,
                      company: ref.read(authProvider).activeCompany,
                    ),
                  ),
                  StatusBadge(status: doc['status']?.toString() ?? 'draft'),
                ],
              ),
              const SizedBox(height: 8),
              Text('Customer: ${doc['party']?['name'] ?? '—'}'),
              Text('Reason: ${doc['return_reason'] ?? '—'}'),
              Text(
                'Total: ${ErpFormat.currency(ErpFormat.toDouble(doc['grand_total']))}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              if (doc['status'] == 'draft')
                ElevatedButton(
                  onPressed: () async {
                    try {
                      await ErpServices.post('/sales-returns/$id/post');
                      if (ctx.mounted) Navigator.pop(ctx);
                      _load();
                      if (mounted) {
                        showErpSnack(context, 'Sales return posted!');
                      }
                    } catch (e) {
                      if (mounted) {
                        showErpSnack(context, apiErrorMessage(e), isError: true);
                      }
                    }
                  },
                  child: const Text('Post Credit Note'),
                ),
              if (doc['status'] == 'posted')
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.rose600),
                  onPressed: () async {
                    final reason = await showReasonDialog(
                      context,
                      title: 'Cancel Credit Note',
                      hint: 'Reason *',
                    );
                    if (reason == null) return;
                    try {
                      await ErpServices.post('/sales-returns/$id/cancel',
                          {'reason': reason});
                      if (ctx.mounted) Navigator.pop(ctx);
                      _load();
                    } catch (e) {
                      if (mounted) {
                        showErpSnack(context, apiErrorMessage(e), isError: true);
                      }
                    }
                  },
                  child: const Text('Cancel Credit Note'),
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

class SalesReturnFormScreen extends ConsumerStatefulWidget {
  const SalesReturnFormScreen({super.key});

  @override
  ConsumerState<SalesReturnFormScreen> createState() =>
      _SalesReturnFormScreenState();
}

class _SalesReturnFormScreenState extends ConsumerState<SalesReturnFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reasonCtrl = TextEditingController(text: 'Sales Return');
  late String _docDate;
  String _seriesId = '';
  String _partyId = '';
  String _partyLabel = '';
  String _godownId = '';
  String _godownLabel = '';
  final List<LineDraft> _lines = [LineDraft()];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _docDate = ref.read(authProvider).defaultDocDate;
    ErpServices.list('/voucher-series', params: {'voucher_type': 'sales_return'})
        .then((s) {
      if (mounted && s.isNotEmpty) {
        setState(() => _seriesId = s.first['id'].toString());
      }
    }).catchError((_) {});
    ErpServices.list('/godowns').then((g) {
      if (mounted && g.isNotEmpty) {
        setState(() {
          _godownId = g.first['id'].toString();
          _godownLabel = g.first['name']?.toString() ?? '';
        });
      }
    }).catchError((_) {});
  }

  Future<void> _save({required bool postNow}) async {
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
    final active = _lines.where((l) => l.itemId.isNotEmpty).toList();
    final lineErr = ErpValidators.validateDocumentLines(
      active.map((l) => l.toValidatorInput()).toList(),
      requireRate: true,
      isInward: true,
      requireSerials: postNow,
    );
    if (lineErr != null) {
      showErpSnack(context, lineErr, isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await ErpServices.post('/sales-returns', {
        if (_seriesId.isNotEmpty) 'voucher_series_id': _seriesId,
        'doc_date': _docDate,
        'party_id': _partyId,
        'godown_id': _godownId,
        'return_reason': _reasonCtrl.text.trim(),
        'post_now': postNow,
        'items': active
            .map((l) => l.toPayload(godownId: _godownId, includePricing: true))
            .toList(),
      });
      if (mounted) {
        showErpSnack(context, 'Sales return saved.');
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
    return Scaffold(
      appBar: AppBar(title: const Text('New Sales Return')),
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
                    DatePickerField(
                      label: 'Return Date *',
                      value: _docDate,
                      minDate: ErpFormat.toLocalYmd(fy?['start_date']?.toString()),
                      maxDate: ErpFormat.toLocalYmd(fy?['end_date']?.toString()),
                      onChanged: (d) => setState(() => _docDate = d),
                    ),
                    const SizedBox(height: 12),
                    AsyncPickerField(
                      label: 'Customer *',
                      valueId: _partyId,
                      valueLabel: _partyLabel,
                      fetchOptions: MasterPickers.customers,
                      onSelected: (opt) => setState(() {
                        _partyId = opt.id;
                        _partyLabel = opt.label;
                      }),
                    ),
                    const SizedBox(height: 12),
                    AsyncPickerField(
                      label: 'Return Godown *',
                      valueId: _godownId,
                      valueLabel: _godownLabel,
                      fetchOptions: MasterPickers.godowns,
                      onSelected: (opt) => setState(() {
                        _godownId = opt.id;
                        _godownLabel = opt.label;
                      }),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _reasonCtrl,
                      decoration: const InputDecoration(labelText: 'Return Reason *'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Reason is required.'
                          : null,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            LineItemsEditor(
              lines: _lines,
              mode: 'inward',
              defaultGodownId: _godownId,
              defaultGodownLabel: _godownLabel,
              onChanged: () => setState(() {}),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving ? null : () => _save(postNow: false),
                  child: const Text('Save Draft'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: _saving ? null : () => _save(postNow: true),
                  child: const Text('Save & Post'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
