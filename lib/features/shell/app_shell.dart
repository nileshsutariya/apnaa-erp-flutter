import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../dashboard/dashboard_screen.dart';
import '../finance/finance_other_screens.dart';
import '../governance/governance_screens.dart';
import '../inventory/inventory_screens.dart';
import '../manufacturing/manufacturing_screens.dart';
import '../masters/masters_other_screens.dart';
import '../payroll/payroll_screens.dart';
import '../purchase/purchase_hub_and_screens.dart';
import '../reports/reports_hub_screen.dart';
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
        title: Column(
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
                      fyCode.isNotEmpty ? '$companyName • FY $fyCode' : companyName,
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
        actions: [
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
