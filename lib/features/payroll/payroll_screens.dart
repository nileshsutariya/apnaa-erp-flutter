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

class EmployeesScreen extends ConsumerStatefulWidget {
  const EmployeesScreen({super.key});

  @override
  ConsumerState<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends ConsumerState<EmployeesScreen> {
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
      final fyId = ref.read(authProvider).activeFinancialYearId;
      final rows = await ErpServices.list('/employees', params: {
        if (fyId != null && fyId.isNotEmpty) 'financial_year_id': fyId,
      });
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

const List<String> _kShortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _monthLabel(int month) {
  final idx = (month - 1).clamp(0, 11);
  return '${_kShortMonths[idx]} ($month)';
}

class PayrollRunsScreen extends ConsumerStatefulWidget {
  const PayrollRunsScreen({super.key});

  @override
  ConsumerState<PayrollRunsScreen> createState() => _PayrollRunsScreenState();
}

class _PayrollRunsScreenState extends ConsumerState<PayrollRunsScreen> {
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

  Future<int?> _pickMonth(BuildContext parentContext, int currentMonth) {
    return showModalBottomSheet<int>(
      context: parentContext,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (pickerCtx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(pickerCtx).size.height * 0.65,
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Select Month',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.pop(pickerCtx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: 12,
                  itemBuilder: (_, i) {
                    final m = i + 1;
                    final isSelected = m == currentMonth;
                    return ListTile(
                      title: Text(
                        _monthLabel(m),
                        style: TextStyle(
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.ink900,
                        ),
                      ),
                      trailing: isSelected
                          ? const Icon(Icons.check,
                              color: AppColors.primary, size: 20)
                          : null,
                      onTap: () => Navigator.pop(pickerCtx, m),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _extractEligibleEmployees(dynamic raw) {
    List<Map<String, dynamic>> toList(dynamic candidate) {
      if (candidate is List) {
        return candidate
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      return const [];
    }

    if (raw is List) return toList(raw);
    if (raw is Map) {
      const listKeys = [
        'employees',
        'eligible_employees',
        'eligible',
        'rows',
        'items',
        'data',
      ];
      for (final key in listKeys) {
        final v = raw[key];
        if (v is List) return toList(v);
      }
      final nested = raw['data'];
      if (nested is Map) {
        for (final key in listKeys) {
          final v = nested[key];
          if (v is List) return toList(v);
        }
      }
    }
    return const [];
  }

  Future<void> _openCreateSelectiveRun() async {
    final now = DateTime.now();
    var month = now.month;
    var year = now.year;
    List<Map<String, dynamic>> eligible = const [];
    final selected = <String>{};
    var loadingEmp = false;
    String? loadError;
    var saving = false;
    var initialLoadStarted = false;
    var sheetClosed = false;
    var loadRequestId = 0;

    Future<void> loadEligible(StateSetter setSheet, BuildContext sheetCtx) async {
      if (sheetClosed || !sheetCtx.mounted) return;
      final requestId = ++loadRequestId;
      setSheet(() {
        loadingEmp = true;
        loadError = null;
        eligible = const [];
        selected.clear();
      });
      try {
        final raw = await ErpServices.report('/payroll-runs/eligible-employees', params: {
          'period_month': month,
          'period_year': year,
        });
        if (requestId != loadRequestId || sheetClosed || !sheetCtx.mounted) {
          return;
        }
        final list = _extractEligibleEmployees(raw);
        eligible = list;
        selected
          ..clear()
          ..addAll(
            list
                .where((e) => e['already_processed'] != true)
                .map((e) => (e['id'] ?? e['employee_id'])?.toString() ?? '')
                .where((id) => id.isNotEmpty),
          );
      } catch (e) {
        if (requestId != loadRequestId || sheetClosed || !sheetCtx.mounted) {
          return;
        }
        loadError = apiErrorMessage(e, 'Failed to load eligible employees.');
      } finally {
        if (requestId == loadRequestId && !sheetClosed && sheetCtx.mounted) {
          setSheet(() => loadingEmp = false);
        }
      }
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (sheetCtx, setSheet) {
          if (!initialLoadStarted) {
            initialLoadStarted = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!sheetClosed && sheetCtx.mounted) {
                loadEligible(setSheet, sheetCtx);
              }
            });
          }
          final viewInsets = MediaQuery.of(sheetCtx).viewInsets.bottom;
          final availableHeight =
              MediaQuery.of(sheetCtx).size.height - viewInsets;
          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + viewInsets),
            child: SizedBox(
              height: (availableHeight * 0.72).clamp(260.0, availableHeight),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('New Selective Payroll Run',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () async {
                            final picked = await _pickMonth(sheetCtx, month);
                            if (picked == null ||
                                picked == month ||
                                sheetClosed ||
                                !sheetCtx.mounted) {
                              return;
                            }
                            setSheet(() => month = picked);
                            loadEligible(setSheet, sheetCtx);
                          },
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Month',
                              isDense: true,
                              suffixIcon: Icon(
                                Icons.keyboard_arrow_down,
                                size: 20,
                                color: AppColors.ink500,
                              ),
                            ),
                            child: Text(
                              _monthLabel(month),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.ink900,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: year,
                          decoration: const InputDecoration(
                              labelText: 'Year', isDense: true),
                          items: [now.year - 1, now.year, now.year + 1]
                              .map((y) => DropdownMenuItem(
                                    value: y,
                                    child: Text('$y'),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v == null || v == year) return;
                            setSheet(() => year = v);
                            loadEligible(setSheet, sheetCtx);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: loadingEmp
                        ? const Center(child: CircularProgressIndicator())
                        : loadError != null
                            ? Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      loadError!,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: AppColors.rose600,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    OutlinedButton(
                                      onPressed: () =>
                                          loadEligible(setSheet, sheetCtx),
                                      child: const Text('Retry'),
                                    ),
                                  ],
                                ),
                              )
                            : eligible.isEmpty
                                ? Center(
                                    child: Text(
                                      'No eligible employees for ${_monthLabel(month)} $year.',
                                    ),
                                  )
                                : ListView(
                                    children: eligible.map((emp) {
                                      final eid = (emp['id'] ?? emp['employee_id'])
                                              ?.toString() ??
                                          '';
                                      final already =
                                          emp['already_processed'] == true;
                                      return CheckboxListTile(
                                        value: selected.contains(eid),
                                        onChanged: already || eid.isEmpty
                                            ? null
                                            : (checked) => setSheet(() {
                                                  if (checked == true) {
                                                    selected.add(eid);
                                                  } else {
                                                    selected.remove(eid);
                                                  }
                                                }),
                                        title: Text(
                                          (emp['name'] ?? emp['full_name'] ?? '')
                                              .toString(),
                                        ),
                                        subtitle: Text(
                                          already
                                              ? 'Already processed in another run'
                                              : (emp['designation']?.toString() ??
                                                  'Staff'),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: already
                                                ? AppColors.amber700
                                                : AppColors.ink500,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                  ),
                  ElevatedButton(
                    onPressed: saving || selected.isEmpty
                        ? null
                        : () async {
                            setSheet(() => saving = true);
                            try {
                              await ErpServices.post('/payroll-runs', {
                                'period_month': month,
                                'period_year': year,
                                'employee_ids': selected.toList(),
                              });
                              if (ctx.mounted) Navigator.pop(ctx);
                              _load();
                              if (mounted) {
                                showErpSnack(
                                  context,
                                  'Payroll run created for ${selected.length} employee(s).',
                                );
                              }
                            } catch (e) {
                              if (mounted) {
                                showErpSnack(context, apiErrorMessage(e),
                                    isError: true);
                              }
                            } finally {
                              if (!sheetClosed && sheetCtx.mounted) {
                                setSheet(() => saving = false);
                              }
                            }
                          },
                    child: Text(
                      saving
                          ? 'Creating…'
                          : 'Create Run (${selected.length} selected)',
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    sheetClosed = true;
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Payroll Runs')),
      floatingActionButton: auth.can('payroll.create')
          ? FloatingActionButton.extended(
              onPressed: _openCreateSelectiveRun,
              icon: const Icon(Icons.add),
              label: const Text('New Run'),
            )
          : null,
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
