import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/session_storage.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';

class WorkspaceSelectionScreen extends ConsumerStatefulWidget {
  const WorkspaceSelectionScreen({super.key});

  @override
  ConsumerState<WorkspaceSelectionScreen> createState() =>
      _WorkspaceSelectionScreenState();
}

class _WorkspaceSelectionScreenState
    extends ConsumerState<WorkspaceSelectionScreen> {
  String? _selectedCompanyId;
  String? _selectedFyId;
  List<Map<String, dynamic>> _financialYears = const [];
  bool _loadingFys = false;
  String? _fyError;
  bool _retryingCompanies = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _initSelectionFromState();
  }

  void _initSelectionFromState() {
    final auth = ref.read(authProvider);
    final lastCompanyId = SessionStorage.lastCompanyId;
    final hasLast = lastCompanyId != null &&
        auth.companies.any((c) => c['id']?.toString() == lastCompanyId);

    if (hasLast) {
      _selectedCompanyId = lastCompanyId;
      _loadFinancialYears(lastCompanyId);
    } else {
      _selectedCompanyId = null;
      _selectedFyId = null;
      _financialYears = const [];
    }
  }

  Future<void> _loadFinancialYears(String companyId) async {
    setState(() {
      _loadingFys = true;
      _fyError = null;
      _selectedFyId = null;
      _financialYears = const [];
    });

    try {
      final fys = await ref
          .read(authProvider.notifier)
          .fetchFinancialYearsForCompany(companyId);
      if (!mounted || _selectedCompanyId != companyId) return;

      String? preselectedFy;
      if (fys.isNotEmpty) {
        final current = fys.firstWhere(
          _isCurrentFy,
          orElse: () => fys.first,
        );
        preselectedFy = current['id']?.toString();
      }

      setState(() {
        _financialYears = fys;
        _selectedFyId = preselectedFy;
        _loadingFys = false;
      });
    } catch (e) {
      if (!mounted || _selectedCompanyId != companyId) return;
      setState(() {
        _loadingFys = false;
        _fyError = apiErrorMessage(
          e,
          'Failed to load financial years. Please try again.',
        );
      });
    }
  }

  Future<void> _retryCompanies() async {
    setState(() => _retryingCompanies = true);
    try {
      await ref.read(authProvider.notifier).retryLoadCompanies();
      if (!mounted) return;
      if (ref.read(authProvider).workspaceLoadError == null &&
          ref.read(authProvider).needsWorkspaceSelection) {
        _initSelectionFromState();
      }
    } finally {
      if (mounted) setState(() => _retryingCompanies = false);
    }
  }

  Future<void> _continue() async {
    final companyId = _selectedCompanyId;
    final fyId = _selectedFyId;
    if (companyId == null || fyId == null) return;

    setState(() => _submitting = true);
    try {
      await ref.read(authProvider.notifier).confirmWorkspace(
            companyId: companyId,
            financialYearId: fyId,
            financialYears: _financialYears,
          );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  static bool _isCurrentFy(Map<String, dynamic> fy) {
    final v = fy['is_current'];
    return v == true || v == 1 || v == '1';
  }

  static String _firstName(Map<String, dynamic>? user) {
    final rawFirst = user?['first_name']?.toString().trim();
    if (rawFirst != null && rawFirst.isNotEmpty) return rawFirst;
    final rawName = user?['name']?.toString().trim();
    if (rawName != null && rawName.isNotEmpty) {
      return rawName.split(RegExp(r'\s+')).first;
    }
    return 'there';
  }

  static String _fyLabel(Map<String, dynamic> fy) {
    final code = fy['code']?.toString() ?? '';
    return _isCurrentFy(fy) ? '$code (current)' : code;
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final firstName = _firstName(auth.user);
    final canContinue = _selectedCompanyId != null &&
        _selectedFyId != null &&
        !_loadingFys &&
        !_submitting;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: auth.workspaceLoadError != null
                          ? _buildCompanyLoadError(auth.workspaceLoadError!)
                          : _buildForm(auth, firstName, canContinue),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      onPressed: _submitting
                          ? null
                          : () => ref.read(authProvider.notifier).logout(),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.ink500,
                      ),
                      child: const Text(
                        'Sign out',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompanyLoadError(String errorMessage) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Choose your workspace',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.ink900,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.rose50,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.rose200),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.error_outline,
                  color: AppColors.rose600, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  errorMessage,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.rose600,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _retryingCompanies ? null : _retryCompanies,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.ink900,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.ink900.withValues(alpha: 0.45),
              disabledForegroundColor: Colors.white70,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: _retryingCompanies
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Retry'),
          ),
        ),
      ],
    );
  }

  Widget _buildForm(AuthState auth, String firstName, bool canContinue) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Choose your workspace',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.ink900,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Welcome back, $firstName. You have access to multiple companies. Pick one to continue.',
          style: const TextStyle(
            fontSize: 13.5,
            color: AppColors.ink500,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'Company *',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.ink700,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: auth.companies
                  .any((c) => c['id']?.toString() == _selectedCompanyId)
              ? _selectedCompanyId
              : null,
          isExpanded: true,
          hint: const Text('Select a company'),
          icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.ink500),
          items: auth.companies
              .map(
                (c) => DropdownMenuItem<String>(
                  value: c['id']?.toString(),
                  child: Text(
                    c['name']?.toString() ?? '',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: _submitting
              ? null
              : (val) {
                  if (val == null || val == _selectedCompanyId) return;
                  setState(() => _selectedCompanyId = val);
                  _loadFinancialYears(val);
                },
        ),
        const SizedBox(height: 16),
        const Text(
          'Financial year *',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.ink700,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: _financialYears
                  .any((f) => f['id']?.toString() == _selectedFyId)
              ? _selectedFyId
              : null,
          isExpanded: true,
          hint: Text(
            _loadingFys
                ? 'Loading financial years…'
                : _selectedCompanyId == null
                    ? 'Select a company first'
                    : 'Select a financial year',
          ),
          icon: _loadingFys
              ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.keyboard_arrow_down, color: AppColors.ink500),
          items: _financialYears
              .map(
                (f) => DropdownMenuItem<String>(
                  value: f['id']?.toString(),
                  child: Text(
                    _fyLabel(f),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: (_selectedCompanyId == null || _loadingFys || _submitting)
              ? null
              : (val) => setState(() => _selectedFyId = val),
        ),
        if (_fyError != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  _fyError!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.rose600,
                  ),
                ),
              ),
              TextButton(
                onPressed: _selectedCompanyId == null
                    ? null
                    : () => _loadFinancialYears(_selectedCompanyId!),
                child: const Text('Retry'),
              ),
            ],
          ),
        ],
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: canContinue ? _continue : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.ink900,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.ink900.withValues(alpha: 0.4),
              disabledForegroundColor: Colors.white70,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14.5,
              ),
            ),
            child: _submitting
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Continue'),
          ),
        ),
      ],
    );
  }
}
