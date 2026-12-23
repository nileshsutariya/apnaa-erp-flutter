import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_client.dart';
import '../core/storage/session_storage.dart';
import '../core/utils/formatters.dart';
import '../core/utils/permission_helper.dart';

class AuthState {
  final bool loading;
  final Map<String, dynamic>? user;
  final List<Map<String, dynamic>> tenants;
  final Map<String, dynamic>? subscriptionStatus;
  final List<String> permissions;
  final bool isOwner;
  final String? activeTenantId;
  final List<Map<String, dynamic>> companies;
  final String? activeCompanyId;
  final List<Map<String, dynamic>> financialYears;
  final String? activeFinancialYearId;
  final String? subscriptionBlockMessage;
  final bool needsWorkspaceSelection;
  final String? workspaceLoadError;

  const AuthState({
    this.loading = true,
    this.user,
    this.tenants = const [],
    this.subscriptionStatus,
    this.permissions = const [],
    this.isOwner = false,
    this.activeTenantId,
    this.companies = const [],
    this.activeCompanyId,
    this.financialYears = const [],
    this.activeFinancialYearId,
    this.subscriptionBlockMessage,
    this.needsWorkspaceSelection = false,
    this.workspaceLoadError,
  });

  bool get isAuthenticated => user != null && SessionStorage.token != null;

  bool get isPlatformAdmin {
    final role = user?['platform_role']?.toString();
    return role == 'saas_admin' ||
        role == 'saas_user' ||
        user?['is_platform_admin'] == true;
  }

  Map<String, dynamic>? get activeCompany {
    if (activeCompanyId == null) return null;
    for (final c in companies) {
      if (c['id']?.toString() == activeCompanyId) return c;
    }
    return null;
  }

  Map<String, dynamic>? get activeFinancialYear {
    if (activeFinancialYearId == null) return null;
    for (final f in financialYears) {
      if (f['id']?.toString() == activeFinancialYearId) return f;
    }
    return null;
  }

  bool get dualGstModeEnabled {
    final s = activeCompany?['settings'];
    if (s is Map) return s['enable_dual_gst_mode'] == true;
    return false;
  }

  String get workspaceKey => '${activeCompanyId ?? ''}-${activeFinancialYearId ?? ''}';

  String get defaultDocDate {
    final today = ErpFormat.ymd(DateTime.now());
    final fy = activeFinancialYear;
    if (fy == null) return today;
    final start = ErpFormat.toLocalYmd(fy['start_date']?.toString());
    final end = ErpFormat.toLocalYmd(fy['end_date']?.toString());
    if (start != null && end != null) {
      if (today.compareTo(start) >= 0 && today.compareTo(end) <= 0) return today;
      return start;
    }
    return today;
  }

  bool can(String permissionSlug) => PermissionHelper.can(
        permissionSlug,
        isOwner: isOwner,
        isPlatformAdmin: isPlatformAdmin,
        permissions: permissions,
      );

  AuthState copyWith({
    bool? loading,
    Map<String, dynamic>? user,
    bool clearUser = false,
    List<Map<String, dynamic>>? tenants,
    Map<String, dynamic>? subscriptionStatus,
    List<String>? permissions,
    bool? isOwner,
    String? activeTenantId,
    bool clearTenant = false,
    List<Map<String, dynamic>>? companies,
    String? activeCompanyId,
    bool clearCompany = false,
    List<Map<String, dynamic>>? financialYears,
    String? activeFinancialYearId,
    bool clearFy = false,
    String? subscriptionBlockMessage,
    bool clearSubBlock = false,
    bool? needsWorkspaceSelection,
    String? workspaceLoadError,
    bool clearWorkspaceError = false,
  }) {
    return AuthState(
      loading: loading ?? this.loading,
      user: clearUser ? null : (user ?? this.user),
      tenants: tenants ?? this.tenants,
      subscriptionStatus: subscriptionStatus ?? this.subscriptionStatus,
      permissions: permissions ?? this.permissions,
      isOwner: isOwner ?? this.isOwner,
      activeTenantId: clearTenant ? null : (activeTenantId ?? this.activeTenantId),
      companies: companies ?? this.companies,
      activeCompanyId: clearCompany ? null : (activeCompanyId ?? this.activeCompanyId),
      financialYears: financialYears ?? this.financialYears,
      activeFinancialYearId:
          clearFy ? null : (activeFinancialYearId ?? this.activeFinancialYearId),
      subscriptionBlockMessage: clearSubBlock
          ? null
          : (subscriptionBlockMessage ?? this.subscriptionBlockMessage),
      needsWorkspaceSelection:
          needsWorkspaceSelection ?? this.needsWorkspaceSelection,
      workspaceLoadError: clearWorkspaceError
          ? null
          : (workspaceLoadError ?? this.workspaceLoadError),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState()) {
    ApiClient.onUnauthorized = _handleUnauthorized;
    ApiClient.onSubscriptionBlocked = (code, msg) {
      state = state.copyWith(subscriptionBlockMessage: msg);
    };
    bootstrap();
  }

  void _handleUnauthorized() {
    state = const AuthState(loading: false);
  }

  void clearSubscriptionBanner() {
    state = state.copyWith(clearSubBlock: true);
  }

  Future<void> bootstrap() async {
    final token = SessionStorage.token;
    if (token == null || token.isEmpty) {
      state = state.copyWith(loading: false);
      return;
    }

    try {
      final res = await ApiClient.dio.get('/auth/me');
      final data = Map<String, dynamic>.from(res.data as Map);

      final tenants = _toMapList(data['tenants']);
      final perms = _toStringList(data['permissions']);
      final isOwner = data['is_owner'] == true;
      final subStatus = data['subscription_status'] is Map
          ? Map<String, dynamic>.from(data['subscription_status'] as Map)
          : null;

      final role = data['platform_role']?.toString();
      if (role == 'saas_admin' || role == 'saas_user') {
        state = state.copyWith(
          loading: false,
          user: data,
          tenants: tenants,
          subscriptionStatus: subStatus,
          permissions: perms,
          isOwner: isOwner,
        );
        return;
      }

      final memberships = _toMapList(data['memberships']);
      final tenantId = data['tenant_id']?.toString() ??
          (data['tenant'] is Map ? data['tenant']['id']?.toString() : null) ??
          (memberships.isNotEmpty ? memberships.first['tenant_id']?.toString() : null) ??
          (tenants.isNotEmpty ? tenants.first['id']?.toString() : null) ??
          SessionStorage.tenantId;

      if (tenantId != null && tenantId.isNotEmpty) {
        await SessionStorage.setTenantId(tenantId);
      }

      List<Map<String, dynamic>> companies = [];
      String? companyId;
      List<Map<String, dynamic>> fys = [];
      String? fyId;

      if (tenantId != null && tenantId.isNotEmpty) {
        try {
          final compRes = await ApiClient.dio.get('/companies');
          companies = _toMapList(ApiClient.extractList(compRes.data));

          final storedCompany = SessionStorage.companyId;
          final matchedCompany = companies.firstWhere(
            (c) => c['id']?.toString() == storedCompany,
            orElse: () => companies.isNotEmpty ? companies.first : <String, dynamic>{},
          );

          if (matchedCompany.isNotEmpty) {
            companyId = matchedCompany['id'].toString();
            await SessionStorage.setCompanyId(companyId);

            final fyRes = await ApiClient.dio.get(
              '/financial-years',
              queryParameters: {'company_id': companyId},
            );
            fys = _toMapList(ApiClient.extractList(fyRes.data));
            fyId = await _pickAndStoreFy(fys);
          } else {
            await SessionStorage.setCompanyId(null);
            await SessionStorage.setFinancialYearId(null);
          }
        } catch (_) {}
      }

      state = AuthState(
        loading: false,
        user: data,
        tenants: tenants,
        subscriptionStatus: subStatus,
        permissions: perms,
        isOwner: isOwner,
        activeTenantId: tenantId,
        companies: companies,
        activeCompanyId: companyId,
        financialYears: fys,
        activeFinancialYearId: fyId,
      );
    } catch (_) {
      state = state.copyWith(loading: false);
    }
  }

  Future<String?> _pickAndStoreFy(List<Map<String, dynamic>> fys) async {
    final storedFy = SessionStorage.financialYearId;
    if (storedFy != null && fys.any((f) => f['id']?.toString() == storedFy)) {
      return storedFy;
    }
    if (fys.isNotEmpty) {
      final current = fys.firstWhere(
        (f) => f['is_current'] == true || f['is_current'] == 1,
        orElse: () => fys.first,
      );
      final id = current['id']?.toString();
      await SessionStorage.setFinancialYearId(id);
      return id;
    }
    await SessionStorage.setFinancialYearId(null);
    return null;
  }

  Future<void> login(String email, String password) async {
    await SessionStorage.clearContext();
    final res = await ApiClient.dio.post('/auth/login', data: {
      'email': email.trim(),
      'password': password,
    });
    final data = Map<String, dynamic>.from(res.data as Map);
    final token = data['access_token']?.toString();
    await SessionStorage.setToken(token);

    final user = Map<String, dynamic>.from(data['user'] as Map);
    final tenants = _toMapList(data['tenants']);
    final perms = _toStringList(data['permissions']);
    final isOwner = data['is_owner'] == true;
    final subStatus = data['subscription_status'] is Map
        ? Map<String, dynamic>.from(data['subscription_status'] as Map)
        : null;

    final role = user['platform_role']?.toString();
    final isPlatformAdmin = role == 'saas_admin' ||
        role == 'saas_user' ||
        user['is_platform_admin'] == true;

    final tenantId = tenants.isNotEmpty ? tenants.first['id']?.toString() : null;
    if (tenantId != null) {
      await SessionStorage.setTenantId(tenantId);
    }

    if (isPlatformAdmin) {
      state = AuthState(
        loading: false,
        user: user,
        tenants: tenants,
        subscriptionStatus: subStatus,
        permissions: perms,
        isOwner: isOwner,
        activeTenantId: tenantId,
      );
      return;
    }

    var companies = _toMapList(data['companies']);
    if (companies.isEmpty && tenants.isNotEmpty) {
      companies = tenants.expand((t) => _toMapList(t['companies'])).toList();
    }

    String? workspaceLoadError;
    if (companies.isEmpty) {
      try {
        final compRes = await ApiClient.dio.get('/companies');
        companies = _toMapList(ApiClient.extractList(compRes.data));
      } catch (e) {
        workspaceLoadError =
            apiErrorMessage(e, 'Failed to load companies. Please try again.');
      }
    }

    if (workspaceLoadError != null) {
      state = AuthState(
        loading: false,
        user: user,
        tenants: tenants,
        subscriptionStatus: subStatus,
        permissions: perms,
        isOwner: isOwner,
        activeTenantId: tenantId,
        companies: const [],
        needsWorkspaceSelection: true,
        workspaceLoadError: workspaceLoadError,
      );
      return;
    }

    if (companies.length > 1) {
      state = AuthState(
        loading: false,
        user: user,
        tenants: tenants,
        subscriptionStatus: subStatus,
        permissions: perms,
        isOwner: isOwner,
        activeTenantId: tenantId,
        companies: companies,
        needsWorkspaceSelection: true,
      );
      return;
    }

    String? companyId;
    List<Map<String, dynamic>> fys = [];
    String? fyId;

    if (companies.length == 1) {
      companyId = companies.first['id']?.toString();
      await SessionStorage.setCompanyId(companyId);
      try {
        final fyRes = await ApiClient.dio.get(
          '/financial-years',
          queryParameters: {'company_id': companyId},
        );
        fys = _toMapList(ApiClient.extractList(fyRes.data));
        fyId = await _pickAndStoreFy(fys);
      } catch (_) {}
    }

    state = AuthState(
      loading: false,
      user: user,
      tenants: tenants,
      subscriptionStatus: subStatus,
      permissions: perms,
      isOwner: isOwner,
      activeTenantId: tenantId,
      companies: companies,
      activeCompanyId: companyId,
      financialYears: fys,
      activeFinancialYearId: fyId,
      needsWorkspaceSelection: false,
    );
  }

  Future<void> retryLoadCompanies() async {
    try {
      final compRes = await ApiClient.dio.get('/companies');
      final companies = _toMapList(ApiClient.extractList(compRes.data));
      if (companies.length == 1) {
        final companyId = companies.first['id']?.toString();
        await SessionStorage.setCompanyId(companyId);
        List<Map<String, dynamic>> fys = [];
        String? fyId;
        if (companyId != null) {
          try {
            final fyRes = await ApiClient.dio.get(
              '/financial-years',
              queryParameters: {'company_id': companyId},
            );
            fys = _toMapList(ApiClient.extractList(fyRes.data));
            fyId = await _pickAndStoreFy(fys);
          } catch (_) {}
        }
        state = state.copyWith(
          companies: companies,
          activeCompanyId: companyId,
          financialYears: fys,
          activeFinancialYearId: fyId,
          clearFy: fyId == null,
          needsWorkspaceSelection: false,
          clearWorkspaceError: true,
        );
      } else {
        state = state.copyWith(
          companies: companies,
          needsWorkspaceSelection: companies.length > 1,
          clearWorkspaceError: true,
        );
      }
    } catch (e) {
      state = state.copyWith(
        needsWorkspaceSelection: true,
        workspaceLoadError:
            apiErrorMessage(e, 'Failed to load companies. Please try again.'),
      );
    }
  }

  Future<List<Map<String, dynamic>>> fetchFinancialYearsForCompany(
      String companyId) async {
    final fyRes = await ApiClient.dio.get(
      '/financial-years',
      queryParameters: {'company_id': companyId},
    );
    return _toMapList(ApiClient.extractList(fyRes.data));
  }

  Future<void> confirmWorkspace({
    required String companyId,
    required String financialYearId,
    required List<Map<String, dynamic>> financialYears,
  }) async {
    await SessionStorage.setCompanyId(companyId);
    await SessionStorage.setFinancialYearId(financialYearId);
    state = state.copyWith(
      activeCompanyId: companyId,
      activeFinancialYearId: financialYearId,
      financialYears: financialYears,
      needsWorkspaceSelection: false,
      clearWorkspaceError: true,
    );
  }

  Future<void> signup({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String companyName,
    String? phone,
  }) async {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim();
    final trimmedCompany = companyName.trim();
    final trimmedPhone = phone?.trim() ?? '';

    if (password != passwordConfirmation) {
      throw const FormatException('Passwords do not match.');
    }

    await SessionStorage.clearContext();
    final res = await ApiClient.dio.post('/auth/signup', data: {
      'name': trimmedName,
      'email': trimmedEmail,
      'password': password,
      'password_confirmation': passwordConfirmation,
      'company_name': trimmedCompany,
      if (trimmedPhone.isNotEmpty) 'phone': trimmedPhone,
    });

    final data = ApiClient.extractMap(res.data);
    final token = (data['access_token'] ?? data['token'])?.toString().trim();
    if (token == null || token.isEmpty) {
      throw const FormatException(
        'Registration succeeded, but no access token was returned. Please sign in.',
      );
    }

    final rawUser = data['user'];
    if (rawUser is! Map) {
      throw const FormatException(
        'Unexpected response from server during registration. Please try again.',
      );
    }
    final user = Map<String, dynamic>.from(rawUser);

    await SessionStorage.setToken(token);

    final tenant = data['tenant'] is Map
        ? Map<String, dynamic>.from(data['tenant'] as Map)
        : null;
    final tenantsFromList = _toMapList(data['tenants']);
    final tenants = tenantsFromList.isNotEmpty
        ? tenantsFromList
        : (tenant != null ? [tenant] : const <Map<String, dynamic>>[]);

    final tenantId = data['tenant_id']?.toString() ??
        tenant?['id']?.toString() ??
        (tenants.isNotEmpty ? tenants.first['id']?.toString() : null);
    if (tenantId != null && tenantId.isNotEmpty) {
      await SessionStorage.setTenantId(tenantId);
    }

    var companies = _toMapList(data['companies']);
    if (companies.isEmpty && tenant != null) {
      companies = _toMapList(tenant['companies']);
    }
    if (companies.isEmpty && tenants.isNotEmpty) {
      companies = tenants.expand((t) => _toMapList(t['companies'])).toList();
    }

    String? companyId;
    List<Map<String, dynamic>> fys = [];
    String? fyId;

    if (companies.isNotEmpty) {
      companyId = companies.first['id']?.toString();
      await SessionStorage.setCompanyId(companyId);
      if (companyId != null && companyId.isNotEmpty) {
        try {
          final fyRes = await ApiClient.dio.get(
            '/financial-years',
            queryParameters: {'company_id': companyId},
          );
          fys = _toMapList(ApiClient.extractList(fyRes.data));
          fyId = await _pickAndStoreFy(fys);
        } catch (_) {}
      }
    }

    final perms = _toStringList(data['permissions']);
    final isOwner = data['is_owner'] is bool ? data['is_owner'] as bool : true;

    state = AuthState(
      loading: false,
      user: user,
      tenants: tenants,
      subscriptionStatus: data['subscription_status'] is Map
          ? Map<String, dynamic>.from(data['subscription_status'] as Map)
          : null,
      permissions: perms,
      isOwner: isOwner,
      activeTenantId: tenantId,
      companies: companies,
      activeCompanyId: companyId,
      financialYears: fys,
      activeFinancialYearId: fyId,
    );
  }

  Future<void> refreshCompaniesAndFy() async {
    final compRes = await ApiClient.dio.get('/companies');
    final companies = _toMapList(ApiClient.extractList(compRes.data));
    String? companyId = SessionStorage.companyId;
    if (companyId == null || !companies.any((c) => c['id']?.toString() == companyId)) {
      companyId = companies.isNotEmpty ? companies.first['id']?.toString() : null;
      await SessionStorage.setCompanyId(companyId);
    }

    List<Map<String, dynamic>> fys = [];
    String? fyId;
    if (companyId != null) {
      final fyRes = await ApiClient.dio.get(
        '/financial-years',
        queryParameters: {'company_id': companyId},
      );
      fys = _toMapList(ApiClient.extractList(fyRes.data));
      fyId = await _pickAndStoreFy(fys);
    }

    state = state.copyWith(
      companies: companies,
      activeCompanyId: companyId,
      clearCompany: companyId == null,
      financialYears: fys,
      activeFinancialYearId: fyId,
      clearFy: fyId == null,
    );
  }

  Future<void> selectCompany(String companyId) async {
    await SessionStorage.setCompanyId(companyId);
    List<Map<String, dynamic>> fys = [];
    String? fyId;
    try {
      final fyRes = await ApiClient.dio.get(
        '/financial-years',
        queryParameters: {'company_id': companyId},
      );
      fys = _toMapList(ApiClient.extractList(fyRes.data));
      fyId = await _pickAndStoreFy(fys);
    } catch (_) {
      await SessionStorage.setFinancialYearId(null);
    }

    state = state.copyWith(
      activeCompanyId: companyId,
      financialYears: fys,
      activeFinancialYearId: fyId,
      clearFy: fyId == null,
    );
  }

  Future<void> selectFinancialYear(String fyId) async {
    await SessionStorage.setFinancialYearId(fyId);
    state = state.copyWith(activeFinancialYearId: fyId);
  }

  void updateActiveCompany(Map<String, dynamic> updated) {
    final id = updated['id']?.toString();
    if (id == null) return;
    final next = state.companies
        .map((c) => c['id']?.toString() == id ? updated : c)
        .toList();
    state = state.copyWith(companies: next);
  }

  Future<void> selectTenant(String tenantId) async {
    await SessionStorage.setTenantId(tenantId);
    await SessionStorage.setCompanyId(null);
    await SessionStorage.setFinancialYearId(null);
    state = state.copyWith(
      activeTenantId: tenantId,
      clearCompany: true,
      clearFy: true,
    );
    await refreshCompaniesAndFy();
  }

  Future<void> logout() async {
    try {
      await ApiClient.dio.post('/auth/logout');
    } catch (_) {}
    await SessionStorage.clearAll();
    state = const AuthState(loading: false);
  }

  static List<Map<String, dynamic>> _toMapList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static List<String> _toStringList(dynamic raw) {
    if (raw is! List) return const [];
    return raw.map((e) => e.toString()).toList();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});
