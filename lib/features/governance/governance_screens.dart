import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../services/erp_services.dart';
import '../../widgets/ui_kit.dart';

class ApprovalRequestsScreen extends StatefulWidget {
  const ApprovalRequestsScreen({super.key});

  @override
  State<ApprovalRequestsScreen> createState() => _ApprovalRequestsScreenState();
}

class _ApprovalRequestsScreenState extends State<ApprovalRequestsScreen> {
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
      final rows = await ErpServices.list('/approval-requests');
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
      appBar: AppBar(title: const Text('Approval Inbox')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? const EmptyStateView(
                  icon: Icons.verified_user_outlined,
                  title: 'No pending approval requests',
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _rows.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final r = _rows[i];
                      final status = r['status']?.toString() ?? 'pending';
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      ErpFormat.titleize(
                                          r['document_type']?.toString()),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15),
                                    ),
                                  ),
                                  StatusBadge(status: status),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Amount: ${ErpFormat.currency(ErpFormat.toDouble(r['amount']))}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                              if (status == 'pending') ...[
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                            foregroundColor: AppColors.rose600),
                                        onPressed: () async {
                                          final reason = await showReasonDialog(
                                            context,
                                            title: 'Reject Request',
                                            hint: 'Rejection reason *',
                                          );
                                          if (reason == null) return;
                                          try {
                                            await ErpServices.post(
                                              '/approval-requests/${r['id']}/reject',
                                              {'reason': reason},
                                            );
                                            _load();
                                            if (mounted) {
                                              showErpSnack(context, 'Rejected.');
                                            }
                                          } catch (e) {
                                            if (mounted) {
                                              showErpSnack(
                                                  context, apiErrorMessage(e),
                                                  isError: true);
                                            }
                                          }
                                        },
                                        child: const Text('Reject'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () async {
                                          try {
                                            await ErpServices.post(
                                              '/approval-requests/${r['id']}/approve',
                                            );
                                            _load();
                                            if (mounted) {
                                              showErpSnack(
                                                  context, 'Approved & posted!');
                                            }
                                          } catch (e) {
                                            if (mounted) {
                                              showErpSnack(
                                                  context, apiErrorMessage(e),
                                                  isError: true);
                                            }
                                          }
                                        },
                                        child: const Text('Approve'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
