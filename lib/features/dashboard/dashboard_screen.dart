import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../services/erp_services.dart';
import '../../widgets/ui_kit.dart';
import '../finance/cash_bank_vouchers_screen.dart';
import '../masters/items_screen.dart';
import '../masters/parties_screen.dart';
import '../purchase/purchase_bill_form_screen.dart';
import '../reports/reports_hub_screen.dart';
import '../sales/delivery_challans_screen.dart';
import '../sales/sales_invoice_form_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String _period = 'current_month';
  bool _hideAmounts = false;
  bool _loading = true;
  Map<String, dynamic>? _data;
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
      final fyId = ref.read(authProvider).activeFinancialYearId;
      final res = await ErpServices.dashboard(
        period: _period,
        financialYearId: fyId,
      );
      if (!mounted) return;
      setState(() {
        _data = res;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(e);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ops = (_data?['operations'] as Map?) ?? const {};
    final proj = (_data?['projections'] as Map?) ?? const {};
    final summary = (_data?['summary'] as Map?) ?? const {};
    final inflow = (_data?['inflow'] as Map?) ?? const {};
    final analytics = (_data?['sale_analytics'] as List?) ?? const [];
    final lowStock = (_data?['low_stock_items'] as List?) ?? const [];
    final activity = (_data?['recent_activity'] as List?) ?? const [];

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _period,
                  decoration: const InputDecoration(
                    labelText: 'Period',
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'current_month', child: Text('Current Month')),
                    DropdownMenuItem(value: 'last_month', child: Text('Last Month')),
                    DropdownMenuItem(value: 'quarter', child: Text('Last 3 Months')),
                    DropdownMenuItem(value: 'fy', child: Text('This Financial Year')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _period = v);
                      _load();
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filledTonal(
                tooltip: _hideAmounts ? 'Show amounts' : 'Hide amounts',
                onPressed: () => setState(() => _hideAmounts = !_hideAmounts),
                icon: Icon(
                  _hideAmounts
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_loading && _data == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 60),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null && _data == null)
            EmptyStateView(
              icon: Icons.cloud_off,
              title: 'Unable to load dashboard',
              subtitle: _error,
              actionLabel: 'Retry',
              onAction: _load,
            )
          else ...[
            GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.48,
              children: [
                KpiCard(
                  label: 'Total Sales',
                  value: ErpFormat.compactCurrency(
                    ErpFormat.toDouble(ops['total_sale']),
                    masked: _hideAmounts,
                  ),
                  subtitle: _data?['period']?['label']?.toString(),
                  icon: Icons.trending_up_rounded,
                  iconBg: AppColors.primarySoft,
                  iconColor: AppColors.primary,
                ),
                KpiCard(
                  label: 'Total Purchase',
                  value: ErpFormat.compactCurrency(
                    ErpFormat.toDouble(ops['total_purchase']),
                    masked: _hideAmounts,
                  ),
                  subtitle: 'Expenses: ${ErpFormat.compactCurrency(ErpFormat.toDouble(ops['total_expenses']), masked: _hideAmounts)}',
                  icon: Icons.shopping_bag_outlined,
                  iconBg: AppColors.indigo50,
                  iconColor: AppColors.indigo600,
                ),
                KpiCard(
                  label: 'Receivables',
                  value: ErpFormat.compactCurrency(
                    ErpFormat.toDouble(proj['total_receivable']),
                    masked: _hideAmounts,
                  ),
                  subtitle: '${_data?['management']?['open_receivables_count'] ?? 0} open bills',
                  icon: Icons.call_received_rounded,
                  iconBg: AppColors.emerald50,
                  iconColor: AppColors.emerald600,
                ),
                KpiCard(
                  label: 'Payables',
                  value: ErpFormat.compactCurrency(
                    ErpFormat.toDouble(proj['total_payable']),
                    masked: _hideAmounts,
                  ),
                  subtitle: '${_data?['management']?['open_payables_count'] ?? 0} open bills',
                  icon: Icons.call_made_rounded,
                  iconBg: AppColors.amber50,
                  iconColor: AppColors.amber700,
                ),
                KpiCard(
                  label: 'Cash & Bank',
                  value: ErpFormat.compactCurrency(
                    ErpFormat.toDouble(inflow['cash_balance']) +
                        ErpFormat.toDouble(inflow['bank_balance']),
                    masked: _hideAmounts,
                  ),
                  subtitle:
                      'Cash ${ErpFormat.compactCurrency(ErpFormat.toDouble(inflow['cash_balance']), masked: _hideAmounts)}',
                  icon: Icons.account_balance_outlined,
                  iconBg: AppColors.emerald50,
                  iconColor: AppColors.emerald600,
                ),
                KpiCard(
                  label: 'Stock Value',
                  value: ErpFormat.compactCurrency(
                    ErpFormat.toDouble(summary['stock_value']),
                    masked: _hideAmounts,
                  ),
                  subtitle:
                      'Net Profit ${ErpFormat.compactCurrency(ErpFormat.toDouble(summary['net_profit']), masked: _hideAmounts)}',
                  icon: Icons.inventory_2_outlined,
                  iconBg: AppColors.amber50,
                  iconColor: AppColors.amber700,
                ),
              ],
            ),
            const SizedBox(height: 18),
            _QuickActionsSection(
              actions: [
                _QuickActionItem(
                  icon: Icons.receipt_long_outlined,
                  label: 'New Invoice',
                  subtitle: 'Create sales bill',
                  accentRole: _QuickActionAccent.primary,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const SalesInvoiceFormScreen()),
                  ),
                ),
                _QuickActionItem(
                  icon: Icons.local_shipping_outlined,
                  label: 'Delivery Challan',
                  subtitle: 'Dispatch & transit',
                  accentRole: _QuickActionAccent.secondary,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const DeliveryChallansScreen()),
                  ),
                ),
                _QuickActionItem(
                  icon: Icons.shopping_cart_outlined,
                  label: 'Purchase Bill',
                  subtitle: 'Record supplier bill',
                  accentRole: _QuickActionAccent.tertiary,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const PurchaseBillFormScreen()),
                  ),
                ),
                _QuickActionItem(
                  icon: Icons.payments_outlined,
                  label: 'Receipt / Pay',
                  subtitle: 'Cash & bank entry',
                  accentRole: _QuickActionAccent.primary,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const CashBankVouchersScreen()),
                  ),
                ),
                _QuickActionItem(
                  icon: Icons.people_outline,
                  label: 'Parties',
                  subtitle: 'Customers & vendors',
                  accentRole: _QuickActionAccent.secondary,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PartiesScreen()),
                  ),
                ),
                _QuickActionItem(
                  icon: Icons.inventory_outlined,
                  label: 'Items',
                  subtitle: 'Stock & pricing',
                  accentRole: _QuickActionAccent.tertiary,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ItemsScreen()),
                  ),
                ),
                _QuickActionItem(
                  icon: Icons.bar_chart_rounded,
                  label: 'Reports & GST',
                  subtitle: 'Analytics & filings',
                  accentRole: _QuickActionAccent.primary,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ReportsHubScreen()),
                  ),
                ),
              ],
            ),
            if (analytics.isNotEmpty) ...[
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Monthly Sales vs Purchase',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 190,
                        child: BarChart(
                          BarChartData(
                            gridData: const FlGridData(show: true, drawVerticalLine: false),
                            borderData: FlBorderData(show: false),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (val, _) {
                                    final idx = val.toInt();
                                    if (idx < 0 || idx >= analytics.length) {
                                      return const SizedBox.shrink();
                                    }
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        analytics[idx]['month']?.toString() ?? '',
                                        style: const TextStyle(fontSize: 10),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            barGroups: List.generate(analytics.length, (i) {
                              final s = ErpFormat.toDouble(analytics[i]['sales']);
                              final p = ErpFormat.toDouble(analytics[i]['purchase']);
                              return BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(
                                    toY: s,
                                    color: AppColors.primary,
                                    width: 7,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  BarChartRodData(
                                    toY: p,
                                    color: AppColors.amber700,
                                    width: 7,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ],
                              );
                            }),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (lowStock.isNotEmpty) ...[
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Low / Out-of-Stock Alerts',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      for (final item in lowStock) ...[
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            item['name']?.toString() ?? '',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                          subtitle: Text(
                            'Avail: ${item['qty_on_hand']} ${item['unit_symbol'] ?? ''} • Reorder: ${item['reorder_level']}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: StatusBadge(status: item['status']?.toString() ?? 'low_stock'),
                        ),
                        const Divider(height: 1),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            if (activity.isNotEmpty) ...[
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Recent Activity',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      for (final a in activity) ...[
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            '${a['type']} • ${a['doc_no']}',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                          subtitle: Text(
                            '${a['party_name'] ?? '—'} • ${ErpFormat.date(a['doc_date']?.toString())}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                ErpFormat.currency(
                                  ErpFormat.toDouble(a['amount']),
                                  masked: _hideAmounts,
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              StatusBadge(status: a['status']?.toString() ?? 'draft'),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

enum _QuickActionAccent { primary, secondary, tertiary }

class _QuickActionItem {
  final IconData icon;
  final String label;
  final String? subtitle;
  final _QuickActionAccent accentRole;
  final VoidCallback onTap;

  const _QuickActionItem({
    required this.icon,
    required this.label,
    this.subtitle,
    this.accentRole = _QuickActionAccent.primary,
    required this.onTap,
  });
}

class _QuickActionsSection extends StatefulWidget {
  final List<_QuickActionItem> actions;

  const _QuickActionsSection({required this.actions});

  @override
  State<_QuickActionsSection> createState() => _QuickActionsSectionState();
}

class _QuickActionsSectionState extends State<_QuickActionsSection>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1.0;
    } else if (_controller.status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int _columnsForWidth(double width) {
    if (width >= 900) return 4;
    if (width >= 560) return 3;
    return 2;
  }

  Color _resolveAccent(ColorScheme scheme, _QuickActionAccent role) {
    switch (role) {
      case _QuickActionAccent.primary:
        return scheme.primary;
      case _QuickActionAccent.secondary:
        return scheme.secondary;
      case _QuickActionAccent.tertiary:
        return scheme.tertiary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final cardHeight = (78.0 * textScale).clamp(78.0, 112.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Quick Actions',
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final crossAxisCount = _columnsForWidth(constraints.maxWidth);
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: widget.actions.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: cardHeight,
              ),
              itemBuilder: (context, index) {
                final item = widget.actions[index];
                final start = (index * 0.06).clamp(0.0, 0.45);
                final end = (start + 0.55).clamp(0.0, 1.0);
                final curved = CurvedAnimation(
                  parent: _controller,
                  curve: Interval(start, end, curve: Curves.easeOutCubic),
                );

                return FadeTransition(
                  opacity: curved,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.12),
                      end: Offset.zero,
                    ).animate(curved),
                    child: _QuickActionCard(
                      icon: item.icon,
                      label: item.label,
                      subtitle: item.subtitle,
                      accentColor: _resolveAccent(scheme, item.accentRole),
                      onTap: item.onTap,
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatefulWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final Color accentColor;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.label,
    this.subtitle,
    required this.accentColor,
    required this.onTap,
  });

  @override
  State<_QuickActionCard> createState() => _QuickActionCardState();
}

class _QuickActionCardState extends State<_QuickActionCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(18);
    final cardBg = theme.cardTheme.color ?? scheme.surface;
    final borderColor =
        scheme.outlineVariant.withValues(alpha: isDark ? 0.55 : 0.75);
    final shadowColor =
        scheme.shadow.withValues(alpha: isDark ? 0.24 : 0.06);
    final iconColor = isDark
        ? Color.lerp(widget.accentColor, scheme.onSurface, 0.28)!
        : widget.accentColor;

    final semanticLabel = widget.subtitle != null
        ? '${widget.label}, ${widget.subtitle}'
        : widget.label;

    return Semantics(
      button: true,
      label: semanticLabel,
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: AnimatedScale(
            scale: _pressed ? 0.97 : 1.0,
            duration: const Duration(milliseconds: 110),
            curve: Curves.easeOutCubic,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: radius,
                border: Border.all(color: borderColor, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: shadowColor,
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: radius,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  borderRadius: radius,
                  splashColor: widget.accentColor.withValues(alpha: 0.12),
                  highlightColor: widget.accentColor.withValues(alpha: 0.06),
                  onHighlightChanged: (value) {
                    if (_pressed != value) {
                      setState(() => _pressed = value);
                    }
                  },
                  onTap: widget.onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(13),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                widget.accentColor.withValues(
                                  alpha: isDark ? 0.26 : 0.16,
                                ),
                                widget.accentColor.withValues(
                                  alpha: isDark ? 0.12 : 0.06,
                                ),
                              ],
                            ),
                            border: Border.all(
                              color: widget.accentColor.withValues(
                                alpha: isDark ? 0.30 : 0.18,
                              ),
                              width: 1,
                            ),
                          ),
                          child: Icon(
                            widget.icon,
                            size: 21,
                            color: iconColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurface,
                                  height: 1.2,
                                ),
                              ),
                              if (widget.subtitle != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  widget.subtitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: scheme.onSurfaceVariant,
                                    height: 1.2,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
