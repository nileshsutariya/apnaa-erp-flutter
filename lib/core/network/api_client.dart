import 'dart:async';
import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../storage/session_storage.dart';

class ApiClient {
  ApiClient._();

  static VoidCallback? onUnauthorized;
  static void Function(String code, String message)? onSubscriptionBlocked;

  static final Dio dio = _createDio();

  static Dio _createDio() {
    final client = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = SessionStorage.token;
          final tenantId = SessionStorage.tenantId;
          final companyId = SessionStorage.companyId;
          final fyId = SessionStorage.financialYearId;
          final branchId = SessionStorage.branchId;

          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          if (tenantId != null) {
            options.headers['X-Tenant-Id'] = tenantId;
          } else {
            options.headers.remove('X-Tenant-Id');
          }
          if (companyId != null) {
            options.headers['X-Company-Id'] = companyId;
          } else {
            options.headers.remove('X-Company-Id');
          }
          if (fyId != null) {
            options.headers['X-Financial-Year-Id'] = fyId;
          } else {
            options.headers.remove('X-Financial-Year-Id');
          }
          if (branchId != null) {
            options.headers['X-Branch-Id'] = branchId;
          } else {
            options.headers.remove('X-Branch-Id');
          }
          handler.next(options);
        },
        onError: (err, handler) async {
          final status = err.response?.statusCode;
          if (status == 401) {
            await SessionStorage.clearAll();
            onUnauthorized?.call();
          } else if (status == 402) {
            final data = err.response?.data;
            final code = (data is Map ? data['code'] : null)?.toString() ?? 'SUBSCRIPTION_EXPIRED';
            final msg = (data is Map ? data['message'] : null)?.toString() ??
                'Your trial or subscription has expired. Please renew to continue.';
            onSubscriptionBlocked?.call(code, msg);
          }
          handler.next(err);
        },
      ),
    );

    return client;
  }

  static List<dynamic> extractList(dynamic data) {
    if (data is List) return data;
    if (data is Map && data['data'] is List) return data['data'] as List<dynamic>;
    return const [];
  }

  static Map<String, dynamic> extractMap(dynamic data) {
    if (data is Map<String, dynamic>) {
      if (data['data'] is Map<String, dynamic>) {
        return data['data'] as Map<String, dynamic>;
      }
      return data;
    }
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return <String, dynamic>{};
  }
}

typedef VoidCallback = void Function();

String _formatValidationField(String field) {
  final lineMatch = RegExp(r'^([a-z_]+)\.(\d+)\.([a-z_]+)$').firstMatch(field);
  if (lineMatch != null) {
    final group = lineMatch.group(1)!;
    final idx = int.tryParse(lineMatch.group(2)!) ?? 0;
    final sub = lineMatch.group(3)!;
    final prefix = group == 'components'
        ? 'Input'
        : group == 'outputs'
            ? 'Output'
            : 'Line';
    final subLabel = sub.replaceAll(RegExp(r'_id$'), '').replaceAll('_', ' ');
    return '$prefix ${idx + 1} ($subLabel)';
  }
  return field
      .replaceAll(RegExp(r'_id$'), '')
      .replaceAll('_', ' ')
      .split(' ')
      .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}

String apiErrorMessage(
  Object error, [
  String fallback = 'Something went wrong. Please try again.',
]) {
  if (error is! DioException) {
    return error.toString();
  }

  if (error.response == null) {
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return 'Request timed out. Please check your connection and try again.';
    }
    return 'Network error — please check your internet connection and retry.';
  }

  final status = error.response?.statusCode;
  final data = error.response?.data;

  if (data is! Map) {
    if (status == 403) return 'You do not have permission to perform this action.';
    if (status == 404) return 'Requested record was not found.';
    if (status == 429) return 'Too many requests. Please wait a moment and try again.';
    return fallback;
  }

  final errors = data['errors'];
  if (errors is Map) {
    final all = <String>[];
    errors.forEach((field, msgs) {
      final label = _formatValidationField(field.toString());
      final list = msgs is List ? msgs : [msgs];
      for (final m in list) {
        final msg = m.toString();
        if (msg.toLowerCase().contains(field.toString().toLowerCase())) {
          all.add(msg);
        } else {
          all.add('$label: $msg');
        }
      }
    });
    if (all.isNotEmpty) return all.join(' • ');
  }

  final creditWarning = data['credit_warning'];
  if (creditWarning is Map && creditWarning['reasons'] is List) {
    final reasons = (creditWarning['reasons'] as List).map((e) => e.toString()).toList();
    if (reasons.isNotEmpty) return reasons.join(' ');
  }

  if (data['message'] != null && data['message'].toString().trim().isNotEmpty) {
    return data['message'].toString();
  }

  return fallback;
}
