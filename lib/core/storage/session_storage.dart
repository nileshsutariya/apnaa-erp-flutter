import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionStorage {
  SessionStorage._();

  static const _secure = FlutterSecureStorage();
  static const _kToken = 'access_token';
  static const _kTenantId = 'tenant_id';
  static const _kCompanyId = 'company_id';
  static const _kFyId = 'financial_year_id';
  static const _kBranchId = 'branch_id';
  static const _kLastCompanyId = 'last_company_id';

  static String? _cachedToken;
  static String? _cachedTenantId;
  static String? _cachedCompanyId;
  static String? _cachedFyId;
  static String? _cachedBranchId;
  static String? _cachedLastCompanyId;

  static Future<void> init() async {
    _cachedToken = await _secure.read(key: _kToken);
    final prefs = await SharedPreferences.getInstance();
    _cachedTenantId = prefs.getString(_kTenantId);
    _cachedCompanyId = prefs.getString(_kCompanyId);
    _cachedFyId = prefs.getString(_kFyId);
    _cachedBranchId = prefs.getString(_kBranchId);
    _cachedLastCompanyId = prefs.getString(_kLastCompanyId);
  }

  static String? get token => _cachedToken;
  static String? get tenantId => _cachedTenantId;
  static String? get companyId => _cachedCompanyId;
  static String? get financialYearId => _cachedFyId;
  static String? get branchId => _cachedBranchId;
  static String? get lastCompanyId => _cachedLastCompanyId;

  static Future<void> setToken(String? value) async {
    _cachedToken = value;
    if (value == null || value.isEmpty) {
      await _secure.delete(key: _kToken);
    } else {
      await _secure.write(key: _kToken, value: value);
    }
  }

  static Future<void> setTenantId(String? value) async {
    _cachedTenantId = _clean(value);
    final prefs = await SharedPreferences.getInstance();
    if (_cachedTenantId == null) {
      await prefs.remove(_kTenantId);
    } else {
      await prefs.setString(_kTenantId, _cachedTenantId!);
    }
  }

  static Future<void> setCompanyId(String? value) async {
    _cachedCompanyId = _clean(value);
    final prefs = await SharedPreferences.getInstance();
    if (_cachedCompanyId == null) {
      await prefs.remove(_kCompanyId);
    } else {
      await prefs.setString(_kCompanyId, _cachedCompanyId!);
      _cachedLastCompanyId = _cachedCompanyId;
      await prefs.setString(_kLastCompanyId, _cachedLastCompanyId!);
    }
  }

  static Future<void> setFinancialYearId(String? value) async {
    _cachedFyId = _clean(value);
    final prefs = await SharedPreferences.getInstance();
    if (_cachedFyId == null) {
      await prefs.remove(_kFyId);
    } else {
      await prefs.setString(_kFyId, _cachedFyId!);
    }
  }

  static Future<void> setBranchId(String? value) async {
    _cachedBranchId = _clean(value);
    final prefs = await SharedPreferences.getInstance();
    if (_cachedBranchId == null) {
      await prefs.remove(_kBranchId);
    } else {
      await prefs.setString(_kBranchId, _cachedBranchId!);
    }
  }

  static Future<void> clearContext() async {
    _cachedTenantId = null;
    _cachedCompanyId = null;
    _cachedFyId = null;
    _cachedBranchId = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kTenantId);
    await prefs.remove(_kCompanyId);
    await prefs.remove(_kFyId);
    await prefs.remove(_kBranchId);
  }

  static Future<void> clearAll() async {
    await setToken(null);
    await clearContext();
  }

  static String? _clean(String? v) {
    if (v == null || v.isEmpty || v == 'null' || v == 'undefined') return null;
    return v;
  }
}
