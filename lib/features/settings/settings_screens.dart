import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../services/erp_services.dart';
import '../../widgets/ui_kit.dart';

class SettingsHubScreen extends ConsumerWidget {
  const SettingsHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final company = auth.activeCompany;
    final fy = auth.activeFinancialYear;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings & Workspace')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    auth.user?['name']?.toString() ?? 'User',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    auth.user?['email']?.toString() ?? '',
                    style: const TextStyle(color: AppColors.ink500, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Active Company: ${company?['name'] ?? '—'}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    'Active Financial Year: ${fy?['code'] ?? '—'}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.business_outlined, color: AppColors.primary),
              title: const Text('Switch Company / Financial Year'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showWorkspaceSwitcherSheet(context, ref),
            ),
          ),
          const SizedBox(height: 8),
          if (auth.can('voucher_series.view'))
            Card(
              child: ListTile(
                leading: const Icon(Icons.format_list_numbered,
                    color: AppColors.primary),
                title: const Text('Voucher Series Prefixes'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const _VoucherSeriesScreen()),
                ),
              ),
            ),
          const SizedBox(height: 8),
          if (auth.isOwner)
            Card(
              child: ListTile(
                leading: const Icon(Icons.manage_accounts_outlined,
                    color: AppColors.primary),
                title: const Text('Team Users & Permissions'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const _TenantUsersScreen()),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.workspace_premium_outlined,
                  color: AppColors.amber700),
              title: const Text('Subscription & Plan'),
              subtitle: Text(
                'Status: ${ErpFormat.titleize(auth.subscriptionStatus?['status']?.toString() ?? 'active')}',
              ),
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.rose600),
            onPressed: () => ref.read(authProvider.notifier).logout(),
            icon: const Icon(Icons.logout),
            label: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}

Future<void> showWorkspaceSwitcherSheet(
    BuildContext context, WidgetRef ref) async {
  final auth = ref.read(authProvider);
  await showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.all(18),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Switch Company',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final c in auth.companies)
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                value: c['id'].toString(),
                groupValue: auth.activeCompanyId,
                title: Text(c['name']?.toString() ?? ''),
                onChanged: (v) async {
                  if (v == null) return;
                  Navigator.pop(ctx);
                  await ref.read(authProvider.notifier).selectCompany(v);
                },
              ),
            const Divider(),
            const SizedBox(height: 8),
            const Text('Switch Financial Year',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final f in auth.financialYears)
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                value: f['id'].toString(),
                groupValue: auth.activeFinancialYearId,
                title: Text(f['code']?.toString() ?? ''),
                subtitle: Text(
                  '${ErpFormat.date(f['start_date']?.toString())} – ${ErpFormat.date(f['end_date']?.toString())}',
                ),
                onChanged: (v) async {
                  if (v == null) return;
                  Navigator.pop(ctx);
                  await ref.read(authProvider.notifier).selectFinancialYear(v);
                },
              ),
          ],
        ),
      ),
    ),
  );
}

class _VoucherSeriesScreen extends StatefulWidget {
  const _VoucherSeriesScreen();

  @override
  State<_VoucherSeriesScreen> createState() => _VoucherSeriesScreenState();
}

class _VoucherSeriesScreenState extends State<_VoucherSeriesScreen> {
  List<Map<String, dynamic>> _rows = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    ErpServices.list('/voucher-series').then((r) {
      if (mounted) {
        setState(() {
          _rows = r;
          _loading = false;
        });
      }
    }).catchError((e) {
      if (mounted) {
        setState(() => _loading = false);
        showErpSnack(context, apiErrorMessage(e), isError: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Voucher Series')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _rows.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final s = _rows[i];
                return Card(
                  child: ListTile(
                    title: Text('${s['name']} (${s['prefix']})',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(ErpFormat.titleize(s['voucher_type']?.toString())),
                    trailing: s['is_default'] == true
                        ? const StatusBadge(status: 'active')
                        : null,
                  ),
                );
              },
            ),
    );
  }
}

class _TenantUsersScreen extends StatefulWidget {
  const _TenantUsersScreen();

  @override
  State<_TenantUsersScreen> createState() => _TenantUsersScreenState();
}

class _TenantUsersScreenState extends State<_TenantUsersScreen> {
  List<Map<String, dynamic>> _rows = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    ErpServices.list('/tenant/users').then((r) {
      if (mounted) {
        setState(() {
          _rows = r;
          _loading = false;
        });
      }
    }).catchError((e) {
      if (mounted) {
        setState(() => _loading = false);
        showErpSnack(context, apiErrorMessage(e), isError: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Team Users')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _rows.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final u = _rows[i];
                return Card(
                  child: ListTile(
                    title: Text(u['name']?.toString() ?? '—',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(u['email']?.toString() ?? ''),
                    trailing: StatusBadge(
                        status: u['is_owner'] == true ? 'active' : 'user'),
                  ),
                );
              },
            ),
    );
  }
}
