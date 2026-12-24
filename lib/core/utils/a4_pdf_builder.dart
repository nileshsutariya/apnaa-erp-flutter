import '../../features/sales/sales_order_pdf_builder.dart';

class A4PdfBuilder {
  A4PdfBuilder._();

  static Future<void> printDocument({
    required String title,
    required Map<String, dynamic> doc,
    required Map<String, dynamic>? company,
    bool showTotals = true,
  }) async {
    final isNonGst = doc['is_gst'] == false;
    final lower = title.toLowerCase();
    final displayTitle = (isNonGst && lower.contains('invoice'))
        ? 'BILL OF SUPPLY'
        : title.toUpperCase();
    final isPurchaseSide = lower.contains('purchase') ||
        lower.contains('bill') ||
        lower.contains('debit');

    await SalesOrderPdfBuilder.printSalesOrder(
      doc: doc,
      company: company,
      documentTitle: displayTitle,
      partyLabel: isPurchaseSide ? 'SUPPLIER' : 'CUSTOMER',
    );
  }
}
