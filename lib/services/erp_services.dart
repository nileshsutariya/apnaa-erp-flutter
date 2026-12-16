import '../core/network/api_client.dart';

class ErpServices {
  ErpServices._();

  // ---- Generic CRUD Helpers ----
  static Future<List<Map<String, dynamic>>> list(
    String path, {
    Map<String, dynamic>? params,
  }) async {
    final res = await ApiClient.dio.get(path, queryParameters: params);
    return ApiClient.extractList(res.data)
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static Future<Map<String, dynamic>> get(String path) async {
    final res = await ApiClient.dio.get(path);
    return ApiClient.extractMap(res.data);
  }

  static Future<Map<String, dynamic>> post(
    String path, [
    Map<String, dynamic>? payload,
  ]) async {
    final res = await ApiClient.dio.post(path, data: payload);
    return ApiClient.extractMap(res.data);
  }

  static Future<Map<String, dynamic>> put(
    String path,
    Map<String, dynamic> payload,
  ) async {
    final res = await ApiClient.dio.put(path, data: payload);
    return ApiClient.extractMap(res.data);
  }

  static Future<Map<String, dynamic>> patch(
    String path,
    Map<String, dynamic> payload,
  ) async {
    final res = await ApiClient.dio.patch(path, data: payload);
    return ApiClient.extractMap(res.data);
  }

  static Future<void> delete(String path) async {
    await ApiClient.dio.delete(path);
  }

  // ---- Specialized Endpoints ----
  static Future<Map<String, dynamic>> gstinLookup(String gstin) async {
    final res = await ApiClient.dio.get('/gstin/lookup', queryParameters: {'gstin': gstin});
    return ApiClient.extractMap(res.data);
  }

  static Future<Map<String, dynamic>> dashboard({
    String period = 'current_month',
    String? financialYearId,
  }) async {
    final res = await ApiClient.dio.get('/dashboard', queryParameters: {
      'period': period,
      if (financialYearId != null) 'financial_year_id': financialYearId,
    });
    return ApiClient.extractMap(res.data);
  }

  static Future<List<Map<String, dynamic>>> itemBatches(
    String itemId, {
    String? godownId,
    String status = 'in_stock',
  }) async {
    final res = await ApiClient.dio.get(
      '/items/$itemId/batches',
      queryParameters: {
        if (godownId != null && godownId.isNotEmpty) 'godown_id': godownId,
        'status': status,
      },
    );
    return ApiClient.extractList(res.data)
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static Future<List<Map<String, dynamic>>> itemSerials(
    String itemId, {
    String? godownId,
    String status = 'in_stock',
    String? batchNo,
    String? search,
  }) async {
    final res = await ApiClient.dio.get(
      '/items/$itemId/serials',
      queryParameters: {
        if (godownId != null && godownId.isNotEmpty) 'godown_id': godownId,
        'status': status,
        if (batchNo != null && batchNo.isNotEmpty) 'batch_no': batchNo,
        if (search != null && search.isNotEmpty) 'search': search,
      },
    );
    return ApiClient.extractList(res.data)
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static Future<Map<String, dynamic>> itemPricingInsights(
    String itemId, {
    String? partyId,
  }) async {
    final res = await ApiClient.dio.get(
      '/items/$itemId/pricing-insights',
      queryParameters: {
        if (partyId != null && partyId.isNotEmpty) 'party_id': partyId,
      },
    );
    return ApiClient.extractMap(res.data);
  }

  static Future<Map<String, dynamic>> lookupBarcode(String code) async {
    final res = await ApiClient.dio.get(
      '/items/lookup-barcode',
      queryParameters: {'code': code},
    );
    return ApiClient.extractMap(res.data);
  }

  static Future<Map<String, dynamic>> partyOutstandingSummary(String partyId) async {
    final res = await ApiClient.dio.get('/parties/$partyId/outstanding-summary');
    return ApiClient.extractMap(res.data);
  }

  static Future<dynamic> report(String endpoint, {Map<String, dynamic>? params}) async {
    final res = await ApiClient.dio.get(endpoint, queryParameters: params);
    return res.data;
  }
}
