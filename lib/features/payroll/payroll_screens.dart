import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../services/erp_services.dart';
import '../../widgets/ui_kit.dart';

class PayrollHubScreen extends ConsumerWidget {
  const PayrollHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Payroll')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (auth.can('employee.view'))
            Card(
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                leading: const Icon(Icons.badge_outlined, color: AppColors.primary),
                title: const Text('Employees',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Employee directory, status & salary structures'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const EmployeesScreen()),
                ),
              ),
            ),
          const SizedBox(height: 10),
          if (auth.can('payroll.view'))
            Card(
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                leading: const Icon(Icons.payments_outlined,
                    color: AppColors.emerald600),
                title: const Text('Payroll Runs',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Compute, post & disburse monthly salaries'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PayrollRunsScreen()),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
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
      final rows = await ErpServices.list('/employees');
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
      appBar: AppBar(title: const Text('Employees')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? const EmptyStateView(
                  icon: Icons.badge_outlined,
                  title: 'No employees yet',
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _rows.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final e = _rows[i];
                      final active = e['status'] == 'active' || e['is_active'] == true;
                      return Card(
                        child: ListTile(
                          title: Text(e['name']?.toString() ?? '—',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                              '${e['designation'] ?? 'Staff'} • ${e['department'] ?? ''}'),
                          trailing: StatusBadge(
                              status: active ? 'active' : 'inactive'),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

class PayrollRunsScreen extends StatefulWidget {
  const PayrollRunsScreen({super.key});

  @override
  State<PayrollRunsScreen> createState() => _PayrollRunsScreenState();
}

class _PayrollRunsScreenState extends State<PayrollRunsScreen> {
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
      final rows = await ErpServices.list('/payroll-runs');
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
      appBar: AppBar(title: const Text('Payroll Runs')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? const EmptyStateView(
                  icon: Icons.payments_outlined,
                  title: 'No payroll runs yet',
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _rows.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final r = _rows[i];
                      final status = r['status']?.toString() ?? 'draft';
                      return Card(
                        child: ListTile(
                          title: Text(
                            '${r['doc_no'] ?? ''} (${r['period_month']}/${r['period_year']})',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            'Net Pay: ${ErpFormat.currency(ErpFormat.toDouble(r['total_net_pay']))}',
                          ),
                          trailing: StatusBadge(status: status),
                          onTap: () async {
                            if (status == 'draft') {
                              await ErpServices.post(
                                  '/payroll-runs/${r['id']}/compute');
                              _load();
                            } else if (status == 'computed') {
                              await ErpServices.post(
                                  '/payroll-runs/${r['id']}/post');
                              _load();
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
