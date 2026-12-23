import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/brand_logo.dart';
import '../dashboard/dashboard_screen.dart';
import '../finance/cash_bank_vouchers_screen.dart';
import '../finance/expenses_screen.dart';
import '../finance/finance_other_screens.dart';
import '../governance/governance_screens.dart';
import '../inventory/inventory_screens.dart';
import '../manufacturing/manufacturing_screens.dart';
import '../masters/items_screen.dart';
import '../masters/masters_other_screens.dart';
import '../masters/parties_screen.dart';
import '../payroll/payroll_screens.dart';
import '../purchase/purchase_bill_form_screen.dart';
import '../purchase/purchase_challans_screen.dart';
import '../purchase/purchase_hub_and_screens.dart';
import '../reports/reports_hub_screen.dart';
import '../sales/delivery_challans_screen.dart';
import '../sales/sales_invoice_form_screen.dart';
import '../sales/sales_invoices_screen.dart';
import '../sales/sales_orders_quotations_returns.dart';
import '../settings/settings_screens.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final companyName = auth.activeCompany?['name']?.toString() ?? 'Apnaa ERP';
    final fyCode = auth.activeFinancialYear?['code']?.toString() ?? '';

    const titles = [
      'Dashboard',
      'Sales & Dispatch',
      'Purchase',
      'Finance & Banking',
      'All Modules',
    ];

    final pages = [
      DashboardScreen(key: ValueKey('dash-${auth.workspaceKey}')),
      SalesHubScreen(key: ValueKey('sales-${auth.workspaceKey}')),
      PurchaseHubScreen(key: ValueKey('purch-${auth.workspaceKey}')),
      FinanceHubScreen(key: ValueKey('fin-${auth.workspaceKey}')),
      _MoreHubScreen(key: ValueKey('more-${auth.workspaceKey}')),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const ApnaaBrandMark(size: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titles[_tabIndex]),
                  InkWell(
                    onTap: () => showWorkspaceSwitcherSheet(context, ref),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            fyCode.isNotEmpty
                                ? '$companyName • FY $fyCode'
                                : companyName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const Icon(Icons.keyboard_arrow_down,
                            size: 15, color: AppColors.primary),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Search modules & reports',
            icon: const Icon(Icons.search),
            onPressed: () => _showGlobalSearchSheet(context, auth),
          ),
          IconButton(
            tooltip: 'Settings & Profile',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsHubScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (auth.subscriptionBlockMessage != null)
            MaterialBanner(
              backgroundColor: AppColors.amber50,
              content: Text(
                auth.subscriptionBlockMessage!,
                style: const TextStyle(fontSize: 12.5, color: AppColors.amber700),
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      ref.read(authProvider.notifier).clearSubscriptionBanner(),
                  child: const Text('Dismiss'),
                ),
              ],
            ),
          Expanded(child: pages[_tabIndex]),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        backgroundColor: Colors.white,
        indicatorColor: AppColors.primarySoft,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard, color: AppColors.primary),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long, color: AppColors.primary),
            label: 'Sales',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined),
            selectedIcon: Icon(Icons.shopping_bag, color: AppColors.primary),
            label: 'Purchase',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet,
                color: AppColors.primary),
            label: 'Finance',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view, color: AppColors.primary),
            label: 'More',
          ),
        ],
      ),
    );
  }
  void _showGlobalSearchSheet(BuildContext context, AuthState auth) {
    final entries = <({String title, String category, IconData icon, Widget page})>[
      if (auth.can('party.view'))
        (title: 'Parties (Customers & Vendors)', category: 'Masters', icon: Icons.people_outline, page: const PartiesScreen()),
      if (auth.can('item.view'))
        (title: 'Items & Services', category: 'Masters', icon: Icons.inventory_2_outlined, page: const ItemsScreen()),
      if (auth.can('sales_invoice.view'))
        (title: 'Sales Invoices', category: 'Sales', icon: Icons.receipt_long_outlined, page: const SalesInvoicesScreen()),
      if (auth.can('sales_invoice.create'))
        (title: 'New Sales Invoice', category: 'Quick Create', icon: Icons.add_box_outlined, page: const SalesInvoiceFormScreen()),
      if (auth.can('sales_quotation.view'))
        (title: 'Sales Quotations', category: 'Sales', icon: Icons.request_quote_outlined, page: const SalesQuotationsScreen()),
      if (auth.can('sales_order.view'))
        (title: 'Sales Orders', category: 'Sales', icon: Icons.shopping_cart_outlined, page: const SalesOrdersScreen()),
      if (auth.can('delivery_challan.view'))
        (title: 'Delivery Challans (Stock OUT)', category: 'Sales', icon: Icons.local_shipping_outlined, page: const DeliveryChallansScreen()),
      if (auth.can('sales_return.view'))
        (title: 'Sales Returns (Credit Note)', category: 'Sales', icon: Icons.keyboard_return_rounded, page: const SalesReturnsScreen()),
      if (auth.can('purchase_bill.view'))
        (title: 'Purchase Bills', category: 'Purchase', icon: Icons.shopping_bag_outlined, page: const PurchaseBillsScreen()),
      if (auth.can('purchase_bill.create'))
        (title: 'New Purchase Bill', category: 'Quick Create', icon: Icons.add_shopping_cart_outlined, page: const PurchaseBillFormScreen()),
      if (auth.can('purchase_order.view'))
        (title: 'Purchase Orders', category: 'Purchase', icon: Icons.work_outline, page: const PurchaseOrdersScreen()),
      if (auth.can('purchase_challan.view'))
        (title: 'Purchase Challans (Stock IN)', category: 'Purchase', icon: Icons.move_to_inbox_outlined, page: const PurchaseChallansScreen()),
      if (auth.can('purchase_return.view'))
        (title: 'Purchase Returns (Debit Note)', category: 'Purchase', icon: Icons.keyboard_return_rounded, page: const PurchaseReturnsScreen()),
      if (auth.can('expense.view'))
        (title: 'Expenses & Categories', category: 'Finance', icon: Icons.receipt_outlined, page: const ExpensesScreen()),
      if (auth.can('cash_bank_voucher.view'))
        (title: 'Receipts, Payments & Contra', category: 'Finance', icon: Icons.payments_outlined, page: const CashBankVouchersScreen()),
      if (auth.can('journal_voucher.view'))
        (title: 'Journal Vouchers', category: 'Finance', icon: Icons.menu_book_outlined, page: const JournalVouchersScreen()),
      if (auth.can('chart_of_accounts.view'))
        (title: 'Cash & Bank Accounts', category: 'Finance', icon: Icons.account_balance_outlined, page: const BankAccountsScreen()),
      if (auth.can('cash_bank_voucher.view'))
        (title: 'Cheque / PDC Register', category: 'Finance', icon: Icons.credit_card_outlined, page: const ChequeRegisterScreen()),
      if (auth.can('bank_reconciliation.manage'))
        (title: 'Bank Reconciliation', category: 'Finance', icon: Icons.compare_arrows_rounded, page: const BankReconciliationScreen()),
      if (auth.can('stock_transfer.view'))
        (title: 'Stock Transfers', category: 'Inventory', icon: Icons.swap_horiz_rounded, page: const StockTransfersScreen()),
      if (auth.can('stock_adjustment.view'))
        (title: 'Stock Adjustments', category: 'Inventory', icon: Icons.tune_rounded, page: const StockAdjustmentsScreen()),
      if (auth.can('item.edit'))
        (title: 'Opening Stock', category: 'Inventory', icon: Icons.add_business_outlined, page: const OpeningStockScreen()),
      if (auth.can('item.view'))
        (title: 'Serial / IMEI Register', category: 'Inventory', icon: Icons.qr_code_2_outlined, page: const SerialLookupScreen()),
      if (auth.can('bill_of_material.view') || auth.can('production_voucher.view') || auth.can('job_work.view'))
        (title: 'Manufacturing & Job Work', category: 'Manufacturing', icon: Icons.precision_manufacturing_outlined, page: const ManufacturingHubScreen()),
      if (auth.can('employee.view'))
        (title: 'Employees', category: 'Payroll', icon: Icons.badge_outlined, page: const EmployeesScreen()),
      if (auth.can('payroll.view'))
        (title: 'Payroll Runs', category: 'Payroll', icon: Icons.payments_outlined, page: const PayrollRunsScreen()),
      if (auth.can('reports.view'))
        (title: 'Reports & GST Suite (P&L, Expense Summary, GSTR)', category: 'Reports', icon: Icons.bar_chart_rounded, page: const ReportsHubScreen()),
      if (auth.can('approval_request.decide'))
        (title: 'Approval Inbox', category: 'Governance', icon: Icons.verified_user_outlined, page: const ApprovalRequestsScreen()),
      (title: 'Settings, Dual GST & Voucher Series', category: 'Settings', icon: Icons.settings_outlined, page: const SettingsHubScreen()),
    ];

    var query = '';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final q = query.trim().toLowerCase();
          final matches = q.isEmpty
              ? entries
              : entries
                  .where((e) =>
                      e.title.toLowerCase().contains(q) ||
                      e.category.toLowerCase().contains(q))
                  .toList();
          return Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.72,
              child: Column(
                children: [
                  TextField(
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Search modules, vouchers, reports…',
                      prefixIcon: Icon(Icons.search, size: 18),
                    ),
                    onChanged: (v) => setSheet(() => query = v),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: matches.isEmpty
                        ? const Center(
                            child: Text('No matching module or report found.'))
                        : ListView.separated(
                            itemCount: matches.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final item = matches[i];
                              return ListTile(
                                leading: Icon(item.icon,
                                    color: AppColors.primary, size: 20),
                                title: Text(item.title,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13.5)),
                                subtitle: Text(item.category,
                                    style: const TextStyle(fontSize: 11.5)),
                                trailing:
                                    const Icon(Icons.chevron_right, size: 18),
                                onTap: () {
                                  Navigator.pop(ctx);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => item.page),
                                  );
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MoreHubScreen extends ConsumerWidget {
  const _MoreHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final modules = [
      (
        title: 'Masters',
        subtitle: 'Parties, Items, CoA, Godowns, Units, Categories',
        icon: Icons.folder_shared_outlined,
        color: AppColors.primary,
        bg: AppColors.primarySoft,
        page: const MastersHubScreen(),
      ),
      (
        title: 'Inventory & Warehouse',
        subtitle: 'Stock Transfers, Adjustments, Opening Stock, Serial Lookup',
        icon: Icons.warehouse_outlined,
        color: AppColors.emerald600,
        bg: AppColors.emerald50,
        page: const InventoryHubScreen(),
      ),
      if (auth.can('reports.view'))
        (
          title: 'Reports & GST Suite',
          subtitle: 'Trial Balance, P&L, Balance Sheet, Ledgers, GSTR-1 & 3B',
          icon: Icons.bar_chart_rounded,
          color: AppColors.indigo600,
          bg: AppColors.indigo50,
          page: const ReportsHubScreen(),
        ),
      if (auth.can('bill_of_material.view') ||
          auth.can('production_voucher.view') ||
          auth.can('job_work.view'))
        (
          title: 'Manufacturing & Job Work',
          subtitle: 'BOMs, Production Vouchers, Job Work Orders & Receipts',
          icon: Icons.precision_manufacturing_outlined,
          color: AppColors.amber700,
          bg: AppColors.amber50,
          page: const ManufacturingHubScreen(),
        ),
      if (auth.can('employee.view') || auth.can('payroll.view'))
        (
          title: 'Payroll',
          subtitle: 'Employees, Salary Structures & Monthly Payroll Runs',
          icon: Icons.badge_outlined,
          color: AppColors.emerald600,
          bg: AppColors.emerald50,
          page: const PayrollHubScreen(),
        ),
      if (auth.can('approval_request.decide'))
        (
          title: 'Approval Inbox',
          subtitle: 'Maker-Checker pending approvals & rejections',
          icon: Icons.verified_user_outlined,
          color: AppColors.rose600,
          bg: AppColors.rose50,
          page: const ApprovalRequestsScreen(),
        ),
      (
        title: 'Settings & Workspace',
        subtitle: 'Company/FY Switcher, Voucher Series, Users & Subscription',
        icon: Icons.settings_outlined,
        color: AppColors.ink700,
        bg: AppColors.scaffoldBg,
        page: const SettingsHubScreen(),
      ),
    ];

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: modules.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final m = modules[i];
        return Card(
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: m.bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(m.icon, color: m.color),
            ),
            title:
                Text(m.title, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(m.subtitle, style: const TextStyle(fontSize: 12.5)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => m.page),
            ),
          ),
        );
      },
    );
  }
}
