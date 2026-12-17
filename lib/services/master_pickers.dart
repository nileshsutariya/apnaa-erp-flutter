import '../services/erp_services.dart';
import '../widgets/async_picker_field.dart';

class MasterPickers {
  MasterPickers._();

  static Future<List<PickerOption>> parties(String q, {String? partyType}) async {
    final rows = await ErpServices.list('/parties', params: {
      if (q.trim().isNotEmpty) 'search': q.trim(),
      if (partyType != null) 'party_type': partyType,
      'per_page': 25,
    });
    return rows
        .map(
          (p) => PickerOption(
            id: p['id'].toString(),
            label: p['name']?.toString() ?? '',
            sublabel: [
              p['party_type']?.toString(),
              p['gstin']?.toString(),
            ].where((e) => e != null && e.isNotEmpty).join(' • '),
            raw: p,
          ),
        )
        .toList();
  }

  static Future<List<PickerOption>> customers(String q) =>
      parties(q, partyType: 'customer');

  static Future<List<PickerOption>> vendors(String q) =>
      parties(q, partyType: 'vendor');

  static Future<List<PickerOption>> items(String q) async {
    final rows = await ErpServices.list('/items', params: {
      if (q.trim().isNotEmpty) 'search': q.trim(),
      'per_page': 25,
    });
    return rows
        .map(
          (i) => PickerOption(
            id: i['id'].toString(),
            label: i['name']?.toString() ?? '',
            sublabel: [
              i['code']?.toString(),
              i['barcode']?.toString(),
              i['hsn_sac_code']?.toString(),
            ].where((e) => e != null && e.isNotEmpty).join(' · '),
            raw: i,
          ),
        )
        .toList();
  }

  static Future<List<PickerOption>> godowns(String q) async {
    final rows = await ErpServices.list('/godowns');
    final filtered = q.trim().isEmpty
        ? rows
        : rows.where((g) => (g['name']?.toString() ?? '')
            .toLowerCase()
            .contains(q.trim().toLowerCase()));
    return filtered
        .map(
          (g) => PickerOption(
            id: g['id'].toString(),
            label: g['name']?.toString() ?? '',
            sublabel: g['code']?.toString(),
            raw: g,
          ),
        )
        .toList();
  }

  static Future<List<PickerOption>> units(String q) async {
    final rows = await ErpServices.list('/units-of-measure', params: {
      if (q.trim().isNotEmpty) 'search': q.trim(),
    });
    return rows
        .map(
          (u) => PickerOption(
            id: u['id'].toString(),
            label: u['symbol']?.toString() ?? u['name']?.toString() ?? '',
            sublabel: u['name']?.toString(),
            raw: u,
          ),
        )
        .toList();
  }

  static Future<List<PickerOption>> accounts(
    String q, {
    bool cashBankOnly = false,
  }) async {
    final rows = await ErpServices.list('/chart-of-accounts', params: {
      if (q.trim().isNotEmpty) 'search': q.trim(),
      'per_page': 50,
    });
    final filtered = rows.where((a) {
      if (!cashBankOnly) return true;
      final t = a['account_type']?.toString();
      return t == 'cash' || t == 'bank' || a['is_bank_account'] == true;
    });
    return filtered
        .map(
          (a) => PickerOption(
            id: a['id'].toString(),
            label: a['name']?.toString() ?? '',
            sublabel: a['account_type']?.toString(),
            raw: a,
          ),
        )
        .toList();
  }

  static Future<List<PickerOption>> boms(String q) async {
    final rows = await ErpServices.list('/bill-of-materials');
    final filtered = q.trim().isEmpty
        ? rows
        : rows.where((b) => (b['name']?.toString() ?? '')
            .toLowerCase()
            .contains(q.trim().toLowerCase()));
    return filtered
        .map(
          (b) => PickerOption(
            id: b['id'].toString(),
            label: b['name']?.toString() ?? '',
            sublabel: 'Yields ${b['output_quantity'] ?? 1}',
            raw: b,
          ),
        )
        .toList();
  }

  static Future<List<PickerOption>> employees(String q) async {
    final rows = await ErpServices.list('/employees', params: {
      if (q.trim().isNotEmpty) 'search': q.trim(),
      'per_page': 25,
    });
    return rows
        .map(
          (e) => PickerOption(
            id: e['id'].toString(),
            label: e['name']?.toString() ?? '',
            sublabel: e['designation']?.toString() ?? e['employee_code']?.toString(),
            raw: e,
          ),
        )
        .toList();
  }

  static Future<List<PickerOption>> purchaseBills(
    String q, {
    String? partyId,
  }) async {
    final rows = await ErpServices.list('/purchase-bills', params: {
      if (q.trim().isNotEmpty) 'search': q.trim(),
      if (partyId != null && partyId.isNotEmpty) 'party_id': partyId,
      'per_page': 25,
    });
    return rows
        .where((b) => b['status']?.toString() != 'cancelled')
        .map(
          (b) => PickerOption(
            id: b['id'].toString(),
            label: b['doc_no']?.toString() ?? '',
            sublabel: [
              if ((b['supplier_invoice_no']?.toString() ?? '').isNotEmpty)
                'Inv ${b['supplier_invoice_no']}',
              b['party']?['name']?.toString(),
              b['doc_date']?.toString().split('T').first,
            ].where((e) => e != null && e.isNotEmpty).join(' · '),
            raw: b,
          ),
        )
        .toList();
  }
}
