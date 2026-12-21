import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'formatters.dart';

class A4PdfBuilder {
  A4PdfBuilder._();

  static Future<void> printDocument({
    required String title,
    required Map<String, dynamic> doc,
    required Map<String, dynamic>? company,
    bool showTotals = true,
  }) async {
    final pdf = pw.Document();
    final items = (doc['items'] is List) ? doc['items'] as List : const [];
    final party = doc['party'] is Map ? doc['party'] as Map : const {};
    final companyName = company?['name']?.toString() ?? 'Apnaa ERP';
    final companyGstin = company?['gstin']?.toString() ?? '';
    final companyAddr = company?['address']?.toString() ?? '';
    final isNonGst = doc['is_gst'] == false;
    final displayTitle = (isNonGst && title.toLowerCase().contains('invoice'))
        ? 'BILL OF SUPPLY'
        : title.toUpperCase();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    companyName,
                    style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
                  ),
                  if (companyGstin.isNotEmpty)
                    pw.Text('GSTIN: $companyGstin', style: const pw.TextStyle(fontSize: 9)),
                  if (companyAddr.isNotEmpty)
                    pw.Text(companyAddr, style: const pw.TextStyle(fontSize: 9)),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    displayTitle,
                    style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    'Doc #: ${doc['doc_no'] ?? '—'}',
                    style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    'Date: ${ErpFormat.date(doc['doc_date']?.toString())}',
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                  pw.Text(
                    'Status: ${ErpFormat.titleize(doc['status']?.toString())}',
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Divider(),
          pw.SizedBox(height: 8),
          if (party.isNotEmpty) ...[
            pw.Text('Party: ${party['name'] ?? '—'}',
                style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
            if ((party['gstin']?.toString() ?? '').isNotEmpty)
              pw.Text('GSTIN: ${party['gstin']}', style: const pw.TextStyle(fontSize: 9)),
            pw.SizedBox(height: 12),
          ],
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            headers: showTotals
                ? (isNonGst
                    ? ['#', 'Item', 'Qty', 'Rate', 'Amount']
                    : ['#', 'Item', 'Qty', 'Rate', 'GST %', 'Amount'])
                : ['#', 'Item', 'Qty', 'Batch / Serials'],
            data: List.generate(items.length, (i) {
              final line = items[i] as Map;
              final item = line['item'] is Map ? line['item'] as Map : const {};
              final unit = line['unit'] is Map ? line['unit'] as Map : const {};
              final name = item['name']?.toString() ?? 'Item';
              final qty = '${line['quantity'] ?? 0} ${unit['symbol'] ?? ''}'.trim();
              final serials = (line['serial_numbers'] is List)
                  ? (line['serial_numbers'] as List).join(', ')
                  : '';
              final batch = line['batch_no']?.toString() ?? '';
              final trackInfo = [
                if (batch.isNotEmpty) 'Batch: $batch',
                if (serials.isNotEmpty) 'SN: $serials',
              ].join(' | ');

              if (showTotals) {
                final itemDesc = trackInfo.isNotEmpty ? '$name\n$trackInfo' : name;
                return isNonGst
                    ? [
                        '${i + 1}',
                        itemDesc,
                        qty,
                        ErpFormat.number(ErpFormat.toDouble(line['rate'])),
                        ErpFormat.number(ErpFormat.toDouble(line['total_amount'] ?? line['line_total'])),
                      ]
                    : [
                        '${i + 1}',
                        itemDesc,
                        qty,
                        ErpFormat.number(ErpFormat.toDouble(line['rate'])),
                        '${line['gst_rate'] ?? 0}%',
                        ErpFormat.number(ErpFormat.toDouble(line['total_amount'] ?? line['line_total'])),
                      ];
              }
              return ['${i + 1}', name, qty, trackInfo.isEmpty ? '—' : trackInfo];
            }),
          ),
          if (showTotals) ...[
            pw.SizedBox(height: 14),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  if (doc['subtotal'] != null)
                    pw.Text(
                      'Taxable: ${ErpFormat.currency(ErpFormat.toDouble(doc['subtotal']))}',
                      style: const pw.TextStyle(fontSize: 9.5),
                    ),
                  if (ErpFormat.toDouble(doc['cgst_amount']) > 0)
                    pw.Text(
                      'CGST: ${ErpFormat.currency(ErpFormat.toDouble(doc['cgst_amount']))}',
                      style: const pw.TextStyle(fontSize: 9.5),
                    ),
                  if (ErpFormat.toDouble(doc['sgst_amount']) > 0)
                    pw.Text(
                      'SGST: ${ErpFormat.currency(ErpFormat.toDouble(doc['sgst_amount']))}',
                      style: const pw.TextStyle(fontSize: 9.5),
                    ),
                  if (ErpFormat.toDouble(doc['igst_amount']) > 0)
                    pw.Text(
                      'IGST: ${ErpFormat.currency(ErpFormat.toDouble(doc['igst_amount']))}',
                      style: const pw.TextStyle(fontSize: 9.5),
                    ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Grand Total: ${ErpFormat.currency(ErpFormat.toDouble(doc['grand_total']))}',
                    style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
          if ((doc['notes']?.toString() ?? '').isNotEmpty) ...[
            pw.SizedBox(height: 14),
            pw.Text('Notes: ${doc['notes']}', style: const pw.TextStyle(fontSize: 9)),
          ],
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (_) async => pdf.save());
  }
}
