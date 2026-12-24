import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../core/constants/indian_states.dart';
import '../../core/utils/formatters.dart';

class SalesOrderPdfBuilder {
  SalesOrderPdfBuilder._();

  static const _borderColor = PdfColor.fromInt(0xFFCBD5E1);
  static const _lightBorderColor = PdfColor.fromInt(0xFFE2E8F0);
  static const _headerBg = PdfColor.fromInt(0xFFF1F5F9);
  static const _totalBg = PdfColor.fromInt(0xFFF8FAFC);
  static const _ink900 = PdfColor.fromInt(0xFF0F172A);
  static const _ink700 = PdfColor.fromInt(0xFF334155);
  static const _ink500 = PdfColor.fromInt(0xFF64748B);

  static final NumberFormat _inrFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final NumberFormat _qtyFormat = NumberFormat('#,##,##0.##', 'en_IN');

  /// Generates the A4 PDF bytes using the Sales Order format and opens the system print/preview dialog.
  static Future<void> printSalesOrder({
    required Map<String, dynamic> doc,
    required Map<String, dynamic>? company,
    String documentTitle = 'SALES ORDER',
    String partyLabel = 'CUSTOMER',
    String? fileNamePrefix,
  }) async {
    final normalizedTitle = documentTitle.trim().isEmpty
        ? 'SALES ORDER'
        : documentTitle.trim().toUpperCase();
    final defaultPrefix = normalizedTitle
        .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final prefix = (fileNamePrefix != null && fileNamePrefix.trim().isNotEmpty)
        ? fileNamePrefix.trim()
        : (defaultPrefix.isEmpty ? 'Sales_Order' : defaultPrefix);
    final docNo = _clean(doc['doc_no'], fallback: prefix.toLowerCase())
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final bytes = await buildPdfBytes(
      doc: doc,
      company: company,
      documentTitle: normalizedTitle,
      partyLabel: partyLabel,
    );
    await Printing.layoutPdf(
      name: '${prefix}_$docNo.pdf',
      onLayout: (_) async => bytes,
    );
  }

  /// Builds the A4 PDF matching the standard Sales Order printed format.
  static Future<Uint8List> buildPdfBytes({
    required Map<String, dynamic> doc,
    required Map<String, dynamic>? company,
    String documentTitle = 'SALES ORDER',
    String partyLabel = 'CUSTOMER',
  }) async {
    final displayTitle = documentTitle.trim().isEmpty
        ? 'SALES ORDER'
        : documentTitle.trim().toUpperCase();
    final displayPartyLabel = partyLabel.trim().isEmpty
        ? 'CUSTOMER'
        : partyLabel.trim().toUpperCase();
    pw.Font baseFont = pw.Font.helvetica();
    pw.Font boldFont = pw.Font.helveticaBold();
    pw.Font italicFont = pw.Font.helveticaOblique();
    pw.Font monoFont = pw.Font.courier();
    pw.Font monoBoldFont = pw.Font.courierBold();
    List<pw.Font> fallbacks = const [];

    try {
      final loaded = await Future.wait([
        PdfGoogleFonts.notoSansRegular(),
        PdfGoogleFonts.notoSansBold(),
        PdfGoogleFonts.notoSansItalic(),
        PdfGoogleFonts.notoSansMonoRegular(),
        PdfGoogleFonts.notoSansMonoBold(),
      ]).timeout(const Duration(seconds: 5));
      baseFont = loaded[0];
      boldFont = loaded[1];
      italicFont = loaded[2];
      monoFont = loaded[3];
      monoBoldFont = loaded[4];
      fallbacks = [baseFont];
    } catch (_) {
      // Fall back to built-in PDF fonts when offline or slow.
    }

    final theme = pw.ThemeData.withFont(
      base: baseFont,
      bold: boldFont,
      italic: italicFont,
      fontFallback: fallbacks,
    );

    final settings = _asMap(company?['settings']);
    final party = _asMap(doc['party']);
    final itemsRaw = doc['items'] is List ? doc['items'] as List : const [];
    final items = itemsRaw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    // ---- Company fields ----
    final companyName = _firstNonEmpty([
      company?['name'],
      company?['legal_name'],
      'Apnaa ERP',
    ]);
    final rawLegalName = company?['legal_name'];
    final rawName = company?['name'];
    final contactPerson = _firstNonEmpty([
      company?['contact_person'],
      settings['contact_person'],
      company?['owner_name'],
      (rawLegalName != rawName) ? rawLegalName : null,
    ]);
    final businessLine = _firstNonEmpty([
      company?['business_line'],
      company?['tagline'],
      settings['business_line'],
      settings['tagline'],
    ]);
    final addressLines = _uniqueNonEmpty([
      company?['address'],
      company?['address_line_1'],
      company?['address_line_2'],
    ]);
    final cityStatePin = _uniqueNonEmpty([
      company?['city'],
      company?['state'] ?? stateNameFromCode(_clean(company?['state_code'])),
      company?['pincode'] ?? company?['postal_code'],
    ]).join(', ');
    final companyGstin = _firstNonEmpty([company?['gstin']]);
    final companyPan = _firstNonEmpty([company?['pan']]);
    final companyCin = _firstNonEmpty([company?['cin'], settings['cin']]);
    final companyStateCode = _firstNonEmpty([company?['state_code']]);
    final companyStateDisplay = _formatStateWithCode(
      companyStateCode,
      _clean(company?['state']),
    );
    final companyPhone = _firstNonEmpty([
      company?['phone'],
      company?['mobile'],
      settings['phone'],
    ]);
    final companyEmail = _firstNonEmpty([
      company?['email'],
      settings['email'],
    ]);
    final companyWebsite = _firstNonEmpty([
      company?['website'],
      settings['website'],
    ]);

    // ---- Document meta ----
    final docNo = _firstNonEmpty([doc['doc_no']], fallback: '–');
    final docDate = _formatDateDdMmYyyy(doc['doc_date']?.toString());
    final status = _firstNonEmpty([doc['status']], fallback: 'draft')
        .replaceAll('_', ' ')
        .toUpperCase();
    final currency = _firstNonEmpty([
      doc['currency'],
      company?['currency'],
      'INR',
    ]).toUpperCase();

    // ---- Customer fields ----
    final customerName = _firstNonEmpty([
      party['name'],
      doc['party_name'],
    ], fallback: '–');
    final customerGstin = _firstNonEmpty([party['gstin'], doc['party_gstin']]);
    final customerStateCode = _firstNonEmpty([
      party['state_code'],
      doc['place_of_supply_state_code'],
      doc['party_state_code'],
    ]);
    final customerStateDisplay = _formatStateWithCode(
      customerStateCode,
      _clean(party['state']),
    );
    final customerPhone = _firstNonEmpty([
      party['phone'],
      party['mobile'],
      doc['party_phone'],
    ]);

    // ---- Line item normalization & totals ----
    double totalQty = 0;
    double computedTaxable = 0;
    double computedTax = 0;
    double computedGrand = 0;

    final taxGroups = <String, _TaxGroup>{};
    final lineRows = <_LineRow>[];

    final docCgst = ErpFormat.toDouble(doc['cgst_amount']);
    final docSgst = ErpFormat.toDouble(doc['sgst_amount']);
    final docIgst = ErpFormat.toDouble(doc['igst_amount']);

    final isInterstate = docIgst > 0 ||
        (docCgst == 0 &&
            docSgst == 0 &&
            companyStateCode.isNotEmpty &&
            customerStateCode.isNotEmpty &&
            companyStateCode != customerStateCode);

    for (var i = 0; i < items.length; i++) {
      final line = items[i];
      final item = _asMap(line['item']);
      final unit = _asMap(line['unit']);

      final rawDesc = _firstNonEmpty([
        line['description'],
        item['name'],
        line['item_name'],
        'Item',
      ]);
      final serials = (line['serial_numbers'] is List)
          ? (line['serial_numbers'] as List).join(', ')
          : '';
      final batch = _firstNonEmpty([line['batch_no']]);
      final trackInfo = [
        if (batch.isNotEmpty) 'Batch: $batch',
        if (serials.isNotEmpty) 'SN: $serials',
      ].join(' | ');
      final desc = trackInfo.isNotEmpty ? '$rawDesc\n$trackInfo' : rawDesc;
      final hsn = _firstNonEmpty([
        line['hsn_sac_code'],
        line['hsn_code'],
        line['sac_code'],
        item['hsn_sac_code'],
        item['hsn_code'],
      ]);
      final qty = ErpFormat.toDouble(line['quantity']);
      final unitLabel = _firstNonEmpty([
        unit['symbol'],
        unit['code'],
        unit['name'],
        line['unit_name'],
      ]);
      final rate = ErpFormat.toDouble(line['rate'] ?? line['unit_price']);
      final discPct = ErpFormat.toDouble(
        line['discount_percent'] ?? line['discount_pct'],
      );
      final discAmt = ErpFormat.toDouble(line['discount_amount']);
      final gstRate = ErpFormat.toDouble(
        line['gst_rate'] ?? line['tax_rate'] ?? item['gst_rate'],
      );

      final gross = qty * rate;
      final taxable = line['taxable_amount'] != null
          ? ErpFormat.toDouble(line['taxable_amount'])
          : line['subtotal'] != null
              ? ErpFormat.toDouble(line['subtotal'])
              : (discPct > 0
                  ? gross * (1 - discPct / 100)
                  : (gross - discAmt));

      final lineTax = line['tax_amount'] != null
          ? ErpFormat.toDouble(line['tax_amount'])
          : (ErpFormat.toDouble(line['cgst_amount']) +
              ErpFormat.toDouble(line['sgst_amount']) +
              ErpFormat.toDouble(line['igst_amount']));
      final effectiveTax =
          lineTax > 0 ? lineTax : (gstRate > 0 ? taxable * gstRate / 100 : 0.0);

      final lineTotal = (line['total_amount'] ?? line['line_total']) != null
          ? ErpFormat.toDouble(line['total_amount'] ?? line['line_total'])
          : (taxable + effectiveTax);

      totalQty += qty;
      computedTaxable += taxable;
      computedTax += effectiveTax;
      computedGrand += lineTotal;

      final hsnDisplay = hsn.isEmpty ? '–' : hsn;
      final rateKey = gstRate.toStringAsFixed(2);
      final groupKey = '$hsnDisplay|$rateKey';
      final group = taxGroups.putIfAbsent(
        groupKey,
        () => _TaxGroup(hsn: hsnDisplay, gstRate: gstRate),
      );
      group.taxable += taxable;
      if (isInterstate) {
        final igst = line['igst_amount'] != null
            ? ErpFormat.toDouble(line['igst_amount'])
            : effectiveTax;
        group.igst += igst;
      } else {
        final cgst = line['cgst_amount'] != null &&
                ErpFormat.toDouble(line['cgst_amount']) > 0
            ? ErpFormat.toDouble(line['cgst_amount'])
            : effectiveTax / 2;
        final sgst = line['sgst_amount'] != null &&
                ErpFormat.toDouble(line['sgst_amount']) > 0
            ? ErpFormat.toDouble(line['sgst_amount'])
            : effectiveTax / 2;
        group.cgst += cgst;
        group.sgst += sgst;
      }

      lineRows.add(
        _LineRow(
          index: i + 1,
          description: desc,
          hsn: hsnDisplay,
          qty: qty,
          unit: unitLabel.isEmpty ? '–' : unitLabel.toUpperCase(),
          rate: rate,
          discPct: discPct,
          taxable: taxable,
          gstRate: gstRate,
          amount: lineTotal,
        ),
      );
    }

    final subtotal = doc['subtotal'] != null
        ? ErpFormat.toDouble(doc['subtotal'])
        : (doc['taxable_amount'] != null
            ? ErpFormat.toDouble(doc['taxable_amount'])
            : computedTaxable);
    final totalTaxFromDoc = docCgst + docSgst + docIgst;
    final totalGst = doc['tax_amount'] != null
        ? ErpFormat.toDouble(doc['tax_amount'])
        : (totalTaxFromDoc > 0 ? totalTaxFromDoc : computedTax);
    final grandTotal = doc['grand_total'] != null
        ? ErpFormat.toDouble(doc['grand_total'])
        : (computedGrand > 0 ? computedGrand : subtotal + totalGst);

    final amountInWords = _amountToIndianWords(grandTotal);

    // ---- Terms & Conditions ----
    final terms = _extractTerms(doc, settings, company);

    // ---- Bank Details ----
    final docBank = _asMap(doc['bank_account']);
    final companyBank = _asMap(company?['bank_account']);
    final settingsBank = _asMap(settings['bank_details']);
    final bankName = _firstNonEmpty([
      docBank['bank_name'],
      docBank['name'],
      company?['bank_name'],
      companyBank['bank_name'],
      companyBank['name'],
      settings['bank_name'],
      settingsBank['bank_name'],
    ]);
    final acName = _firstNonEmpty([
      docBank['account_name'],
      docBank['holder_name'],
      company?['bank_account_name'],
      company?['account_holder_name'],
      companyBank['account_name'],
      settings['bank_account_name'],
      settingsBank['account_name'],
    ]);
    final acNo = _firstNonEmpty([
      docBank['account_number'],
      docBank['account_no'],
      company?['bank_account_number'],
      company?['account_number'],
      companyBank['account_number'],
      settings['bank_account_number'],
      settingsBank['account_number'],
    ]);

    // ---- Declaration ----
    final isOrder = displayTitle.contains('ORDER');
    final declaration = _firstNonEmpty([
      doc['declaration'],
      settings['declaration'],
      company?['declaration'],
      'We declare that this ${isOrder ? 'order' : 'document'} shows the actual price of the goods/services described and that all particulars are true and correct.',
    ]);

    // ---- Authorized Signatory image (optional URL or base64 data URI) ----
    final signatureRaw = _firstNonEmpty([
      doc['signature_url'],
      doc['authorized_signature_url'],
      company?['signature_url'],
      company?['authorized_signature_url'],
      company?['signature_path'],
      company?['signature'],
      settings['signature_url'],
      settings['authorized_signature_url'],
      settings['signature'],
    ]);
    final signatureImage = await _loadSignatureImage(signatureRaw);

    // ---- Text Styles ----
    final labelStyle = pw.TextStyle(
      fontSize: 6.8,
      fontWeight: pw.FontWeight.bold,
      color: _ink500,
    );
    final bodyStyle = const pw.TextStyle(fontSize: 7.5, color: _ink700);
    final boldBodyStyle = pw.TextStyle(
      fontSize: 7.5,
      fontWeight: pw.FontWeight.bold,
      color: _ink900,
    );
    final monoStyle = pw.TextStyle(
      font: monoFont,
      fontSize: 7.3,
      color: _ink900,
    );
    final monoBoldStyle = pw.TextStyle(
      font: monoBoldFont,
      fontSize: 7.5,
      fontWeight: pw.FontWeight.bold,
      color: _ink900,
    );

    final pdf = pw.Document(
      title: '$displayTitle $docNo',
      author: companyName,
      theme: theme,
    );

    // Sum tax groups for TAX TOTAL row
    double taxSumTaxable = 0;
    double taxSumCgst = 0;
    double taxSumSgst = 0;
    double taxSumIgst = 0;
    for (final g in taxGroups.values) {
      taxSumTaxable += g.taxable;
      taxSumCgst += g.cgst;
      taxSumSgst += g.sgst;
      taxSumIgst += g.igst;
    }
    final taxSumTotal = taxSumCgst + taxSumSgst + taxSumIgst;

    // Estimate empty spacer height so 1-page orders stretch cleanly to full A4
    // with continuous vertical column dividers down to the TOTAL row.
    final estimatedExtraBottom =
        (taxGroups.length > 1 ? (taxGroups.length - 1) * 14.0 : 0.0) +
            (terms.length > 3 ? (terms.length - 3) * 10.0 : 0.0);
    final estimatedItemsHeight =
        lineRows.isEmpty ? 20.0 : lineRows.length * 20.0;
    final fillerHeight = lineRows.length <= 14
        ? (330.0 - estimatedItemsHeight - estimatedExtraBottom).clamp(24.0, 320.0)
        : 0.0;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),
        build: (context) => [
          // Top bordered frame wrapper: Header + Company/Meta + Customer
          pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: _borderColor, width: 0.8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                // 1. Header bar
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: const pw.BoxDecoration(
                    color: _headerBg,
                    border: pw.Border(
                      bottom: pw.BorderSide(color: _borderColor, width: 0.8),
                    ),
                  ),
                  child: pw.Row(
                    children: [
                      pw.Expanded(
                        child: pw.Text(
                          'ORIGINAL FOR RECIPIENT',
                          style: pw.TextStyle(
                            font: monoBoldFont,
                            fontSize: 7,
                            color: _ink700,
                          ),
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Center(
                          child: pw.Text(
                            displayTitle,
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(
                              fontSize: displayTitle.length > 18 ? 9.5 : 11.5,
                              fontWeight: pw.FontWeight.bold,
                              color: _ink900,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Align(
                          alignment: pw.Alignment.centerRight,
                          child: pw.Text(
                            'STATUS: $status',
                            style: pw.TextStyle(
                              font: monoBoldFont,
                              fontSize: 7,
                              color: _ink700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. Company block (left) + Document meta grid (right)
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      flex: 58,
                      child: pw.Container(
                        padding: const pw.EdgeInsets.all(10),
                        decoration: const pw.BoxDecoration(
                          border: pw.Border(
                            right: pw.BorderSide(
                              color: _borderColor,
                              width: 0.8,
                            ),
                          ),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              companyName.toUpperCase(),
                              style: pw.TextStyle(
                                fontSize: 11,
                                fontWeight: pw.FontWeight.bold,
                                color: _ink900,
                              ),
                            ),
                            if (contactPerson.isNotEmpty) ...[
                              pw.SizedBox(height: 1.5),
                              pw.Text(contactPerson, style: bodyStyle),
                            ],
                            if (businessLine.isNotEmpty) ...[
                              pw.SizedBox(height: 1.5),
                              pw.Text(
                                businessLine,
                                style: pw.TextStyle(
                                  fontSize: 7.2,
                                  fontStyle: pw.FontStyle.italic,
                                  color: _ink500,
                                ),
                              ),
                            ],
                            if (addressLines.isNotEmpty) ...[
                              pw.SizedBox(height: 2),
                              pw.Text(
                                addressLines.join(', '),
                                style: bodyStyle,
                              ),
                            ],
                            if (cityStatePin.isNotEmpty) ...[
                              pw.SizedBox(height: 1),
                              pw.Text(cityStatePin, style: bodyStyle),
                            ],
                            pw.SizedBox(height: 4),
                            pw.Wrap(
                              spacing: 10,
                              runSpacing: 2,
                              children: [
                                _inlineField(
                                  'GSTIN: ',
                                  companyGstin,
                                  boldBodyStyle,
                                  monoStyle,
                                ),
                                if (companyPan.isNotEmpty)
                                  _inlineField(
                                    'PAN: ',
                                    companyPan,
                                    boldBodyStyle,
                                    monoStyle,
                                  ),
                                if (companyCin.isNotEmpty)
                                  _inlineField(
                                    'CIN: ',
                                    companyCin,
                                    boldBodyStyle,
                                    monoStyle,
                                  ),
                              ],
                            ),
                            pw.SizedBox(height: 2),
                            _inlineField(
                              'State: ',
                              companyStateDisplay,
                              boldBodyStyle,
                              bodyStyle,
                            ),
                            pw.SizedBox(height: 2),
                            pw.Wrap(
                              spacing: 10,
                              runSpacing: 2,
                              children: [
                                if (companyPhone.isNotEmpty)
                                  _inlineField(
                                    'Ph: ',
                                    companyPhone,
                                    boldBodyStyle,
                                    bodyStyle,
                                  ),
                                if (companyEmail.isNotEmpty)
                                  _inlineField(
                                    'Email: ',
                                    companyEmail,
                                    boldBodyStyle,
                                    bodyStyle,
                                  ),
                                if (companyWebsite.isNotEmpty)
                                  _inlineField(
                                    'Web: ',
                                    companyWebsite,
                                    boldBodyStyle,
                                    bodyStyle,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    pw.Expanded(
                      flex: 42,
                      child: pw.Column(
                        children: [
                          pw.Row(
                            children: [
                              pw.Expanded(
                                child: _metaCell(
                                  label: 'DOCUMENT NO.',
                                  value: docNo,
                                  labelStyle: labelStyle,
                                  valueStyle: monoBoldStyle.copyWith(
                                    fontSize: 8.5,
                                  ),
                                  borderRight: true,
                                  borderBottom: true,
                                ),
                              ),
                              pw.Expanded(
                                child: _metaCell(
                                  label: 'DATE',
                                  value: docDate,
                                  labelStyle: labelStyle,
                                  valueStyle: monoBoldStyle.copyWith(
                                    fontSize: 8.5,
                                  ),
                                  borderBottom: true,
                                ),
                              ),
                            ],
                          ),
                          pw.Row(
                            children: [
                              pw.Expanded(
                                child: _metaCell(
                                  label: 'CURRENCY',
                                  value: currency,
                                  labelStyle: labelStyle,
                                  valueStyle: monoStyle.copyWith(fontSize: 8),
                                  borderRight: true,
                                ),
                              ),
                              pw.Expanded(
                                child: _metaCell(
                                  label: 'TYPE',
                                  value: displayTitle,
                                  labelStyle: labelStyle,
                                  valueStyle: monoStyle.copyWith(fontSize: 7.5),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // 3. Customer block
                pw.Container(
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      top: pw.BorderSide(color: _borderColor, width: 0.8),
                    ),
                  ),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Expanded(
                        flex: 58,
                        child: pw.Container(
                          padding: const pw.EdgeInsets.all(10),
                          decoration: const pw.BoxDecoration(
                            border: pw.Border(
                              right: pw.BorderSide(
                                color: _borderColor,
                                width: 0.8,
                              ),
                            ),
                          ),
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(displayPartyLabel, style: labelStyle),
                              pw.SizedBox(height: 2),
                              pw.Text(
                                customerName,
                                style: pw.TextStyle(
                                  fontSize: 9,
                                  fontWeight: pw.FontWeight.bold,
                                  color: _ink900,
                                ),
                              ),
                              pw.SizedBox(height: 3),
                              pw.Wrap(
                                spacing: 10,
                                runSpacing: 2,
                                children: [
                                  _inlineField(
                                    'GSTIN: ',
                                    customerGstin,
                                    boldBodyStyle,
                                    monoStyle,
                                  ),
                                  _inlineField(
                                    'State: ',
                                    customerStateDisplay,
                                    boldBodyStyle,
                                    bodyStyle,
                                  ),
                                  if (customerPhone.isNotEmpty)
                                    _inlineField(
                                      'Ph: ',
                                      customerPhone,
                                      boldBodyStyle,
                                      bodyStyle,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      pw.Expanded(
                        flex: 42,
                        child: pw.SizedBox(height: 44),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 4. Items table (separate pw.Table so long lists paginate cleanly)
          pw.Table(
            border: const pw.TableBorder(
              left: pw.BorderSide(color: _borderColor, width: 0.8),
              right: pw.BorderSide(color: _borderColor, width: 0.8),
              bottom: pw.BorderSide(color: _borderColor, width: 0.8),
              verticalInside: pw.BorderSide(color: _lightBorderColor, width: 0.6),
            ),
            columnWidths: const {
              0: pw.FixedColumnWidth(20), // #
              1: pw.FlexColumnWidth(2.8), // Description
              2: pw.FixedColumnWidth(46), // HSN/SAC
              3: pw.FixedColumnWidth(34), // Qty
              4: pw.FixedColumnWidth(32), // Unit
              5: pw.FixedColumnWidth(58), // Rate
              6: pw.FixedColumnWidth(34), // Disc%
              7: pw.FixedColumnWidth(60), // Taxable
              8: pw.FixedColumnWidth(34), // GST%
              9: pw.FixedColumnWidth(64), // Amount
            },
            children: [
              // Table header
              pw.TableRow(
                repeat: true,
                decoration: const pw.BoxDecoration(
                  color: _headerBg,
                  border: pw.Border(
                    bottom: pw.BorderSide(color: _borderColor, width: 0.7),
                  ),
                ),
                children: [
                  _th('#', pw.TextAlign.center),
                  _th('DESCRIPTION OF GOODS /\nSERVICES', pw.TextAlign.left),
                  _th('HSN/SAC', pw.TextAlign.center),
                  _th('QTY', pw.TextAlign.right),
                  _th('UNIT', pw.TextAlign.center),
                  _th('RATE', pw.TextAlign.right),
                  _th('DISC%', pw.TextAlign.right),
                  _th('TAXABLE', pw.TextAlign.right),
                  _th('GST%', pw.TextAlign.right),
                  _th('AMOUNT', pw.TextAlign.right),
                ],
              ),
              if (lineRows.isEmpty)
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      bottom: pw.BorderSide(color: _lightBorderColor, width: 0.6),
                    ),
                  ),
                  children: [
                    _td('–', pw.TextAlign.center, monoStyle),
                    _td('No items', pw.TextAlign.left, bodyStyle),
                    _td('–', pw.TextAlign.center, monoStyle),
                    _td('–', pw.TextAlign.right, monoStyle),
                    _td('–', pw.TextAlign.center, bodyStyle),
                    _td('–', pw.TextAlign.right, monoStyle),
                    _td('–', pw.TextAlign.right, monoStyle),
                    _td('–', pw.TextAlign.right, monoStyle),
                    _td('–', pw.TextAlign.right, monoStyle),
                    _td('–', pw.TextAlign.right, monoStyle),
                  ],
                ),
              for (final row in lineRows)
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      bottom: pw.BorderSide(color: _lightBorderColor, width: 0.6),
                    ),
                  ),
                  children: [
                    _td('${row.index}', pw.TextAlign.center, monoStyle),
                    _td(row.description, pw.TextAlign.left, boldBodyStyle),
                    _td(row.hsn, pw.TextAlign.center, monoStyle),
                    _td(_qtyFormat.format(row.qty), pw.TextAlign.right, monoStyle),
                    _td(row.unit, pw.TextAlign.center, bodyStyle),
                    _td(_inr(row.rate), pw.TextAlign.right, monoStyle),
                    _td(
                      row.discPct > 0 ? '${_qtyFormat.format(row.discPct)}%' : '–',
                      pw.TextAlign.right,
                      monoStyle,
                    ),
                    _td(_inr(row.taxable), pw.TextAlign.right, monoStyle),
                    _td(
                      row.gstRate > 0 ? '${_qtyFormat.format(row.gstRate)}%' : '–',
                      pw.TextAlign.right,
                      monoStyle,
                    ),
                    _td(_inr(row.amount), pw.TextAlign.right, monoBoldStyle),
                  ],
                ),
              // Full-page A4 filler row with continuous vertical column dividers
              if (fillerHeight > 0)
                pw.TableRow(
                  children: List.generate(
                    10,
                    (idx) => pw.SizedBox(height: idx == 0 ? fillerHeight : 1),
                  ),
                ),
              // Total row
              pw.TableRow(
                decoration: const pw.BoxDecoration(
                  color: _totalBg,
                  border: pw.Border(
                    top: pw.BorderSide(color: _borderColor, width: 0.7),
                  ),
                ),
                children: [
                  _td('', pw.TextAlign.center, monoBoldStyle),
                  _td(
                    'TOTAL (${lineRows.length} ITEMS)',
                    pw.TextAlign.right,
                    pw.TextStyle(
                      fontSize: 7.2,
                      fontWeight: pw.FontWeight.bold,
                      color: _ink900,
                    ),
                  ),
                  _td('', pw.TextAlign.center, monoBoldStyle),
                  _td(_qtyFormat.format(totalQty), pw.TextAlign.right, monoBoldStyle),
                  _td('', pw.TextAlign.center, monoBoldStyle),
                  _td('', pw.TextAlign.right, monoBoldStyle),
                  _td('', pw.TextAlign.right, monoBoldStyle),
                  _td(_inr(subtotal), pw.TextAlign.right, monoBoldStyle),
                  _td('', pw.TextAlign.right, monoBoldStyle),
                  _td(_inr(grandTotal), pw.TextAlign.right, monoBoldStyle),
                ],
              ),
            ],
          ),

          // 5. Totals + Tax Summary
          pw.Container(
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                left: pw.BorderSide(color: _borderColor, width: 0.8),
                right: pw.BorderSide(color: _borderColor, width: 0.8),
                bottom: pw.BorderSide(color: _borderColor, width: 0.8),
              ),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Left: Amount in words + HSN/SAC tax summary table
                pw.Expanded(
                  flex: 58,
                  child: pw.Container(
                    padding: const pw.EdgeInsets.all(8),
                    decoration: const pw.BoxDecoration(
                      border: pw.Border(
                        right: pw.BorderSide(color: _borderColor, width: 0.8),
                      ),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('AMOUNT CHARGEABLE (IN WORDS)', style: labelStyle),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          amountInWords,
                          style: pw.TextStyle(
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                            color: _ink900,
                          ),
                        ),
                        pw.SizedBox(height: 7),
                        _buildTaxSummaryTable(
                          groups: taxGroups.values.toList(),
                          isInterstate: isInterstate,
                          sumTaxable: taxSumTaxable,
                          sumCgst: taxSumCgst,
                          sumSgst: taxSumSgst,
                          sumIgst: taxSumIgst,
                          sumTotal: taxSumTotal,
                          monoStyle: monoStyle,
                          monoBoldStyle: monoBoldStyle,
                        ),
                      ],
                    ),
                  ),
                ),

                // Right: Taxable Value, Total GST / Tax, Grand Total
                pw.Expanded(
                  flex: 42,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                    children: [
                      _summaryRow(
                        'Taxable Value',
                        _inr(subtotal),
                        const pw.TextStyle(fontSize: 8, color: _ink700),
                        monoStyle.copyWith(fontSize: 8.2),
                      ),
                      pw.Divider(color: _lightBorderColor, thickness: 0.6, height: 0.6),
                      _summaryRow(
                        'Total GST / Tax',
                        _inr(totalGst),
                        const pw.TextStyle(fontSize: 8, color: _ink700),
                        monoStyle.copyWith(fontSize: 8.2),
                      ),
                      pw.Divider(color: _borderColor, thickness: 0.8, height: 0.8),
                      pw.Container(
                        color: _headerBg,
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        child: pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              'Grand Total',
                              style: pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                                color: _ink900,
                              ),
                            ),
                            pw.Text(
                              _inr(grandTotal),
                              style: pw.TextStyle(
                                font: monoBoldFont,
                                fontSize: 10.2,
                                fontWeight: pw.FontWeight.bold,
                                color: _ink900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 6 & 7. Terms & Conditions (left) + Company's Bank Details (right)
          pw.Container(
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                left: pw.BorderSide(color: _borderColor, width: 0.8),
                right: pw.BorderSide(color: _borderColor, width: 0.8),
                bottom: pw.BorderSide(color: _borderColor, width: 0.8),
              ),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  flex: 58,
                  child: pw.Container(
                    padding: const pw.EdgeInsets.all(8),
                    decoration: const pw.BoxDecoration(
                      border: pw.Border(
                        right: pw.BorderSide(color: _borderColor, width: 0.8),
                      ),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('TERMS & CONDITIONS', style: labelStyle),
                        pw.SizedBox(height: 3),
                        if (terms.isEmpty)
                          pw.SizedBox(height: 22)
                        else
                          for (var i = 0; i < terms.length; i++)
                            pw.Padding(
                              padding: const pw.EdgeInsets.only(bottom: 1.5),
                              child: pw.Text(
                                '${i + 1}. ${terms[i]}',
                                style: const pw.TextStyle(
                                  fontSize: 7.2,
                                  color: _ink700,
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
                pw.Expanded(
                  flex: 42,
                  child: pw.Container(
                    padding: const pw.EdgeInsets.all(8),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text("COMPANY'S BANK DETAILS", style: labelStyle),
                        pw.SizedBox(height: 3),
                        _bankRow('Bank Name:', bankName, bodyStyle, boldBodyStyle),
                        _bankRow('A/C Name:', acName, bodyStyle, boldBodyStyle),
                        _bankRow('A/C No.:', acNo, bodyStyle, monoBoldStyle),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 8. Declaration (left) + Signatory (right)
          pw.Container(
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                left: pw.BorderSide(color: _borderColor, width: 0.8),
                right: pw.BorderSide(color: _borderColor, width: 0.8),
                bottom: pw.BorderSide(color: _borderColor, width: 0.8),
              ),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  flex: 58,
                  child: pw.Container(
                    padding: const pw.EdgeInsets.all(8),
                    constraints: const pw.BoxConstraints(minHeight: 58),
                    decoration: const pw.BoxDecoration(
                      border: pw.Border(
                        right: pw.BorderSide(color: _borderColor, width: 0.8),
                      ),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('DECLARATION', style: labelStyle),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          declaration,
                          style: const pw.TextStyle(
                            fontSize: 7.2,
                            color: _ink700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                pw.Expanded(
                  flex: 42,
                  child: pw.Container(
                    padding: const pw.EdgeInsets.all(8),
                    constraints: const pw.BoxConstraints(minHeight: 58),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          'For $companyName',
                          style: pw.TextStyle(
                            fontSize: 7.8,
                            fontWeight: pw.FontWeight.bold,
                            color: _ink900,
                          ),
                        ),
                        if (signatureImage != null)
                          pw.Padding(
                            padding: const pw.EdgeInsets.symmetric(vertical: 4),
                            child: pw.Image(
                              signatureImage,
                              height: 30,
                              width: 96,
                              fit: pw.BoxFit.contain,
                            ),
                          )
                        else
                          pw.SizedBox(height: 28),
                        pw.Container(
                          width: 110,
                          decoration: const pw.BoxDecoration(
                            border: pw.Border(
                              top: pw.BorderSide(
                                color: _borderColor,
                                width: 0.8,
                              ),
                            ),
                          ),
                          padding: const pw.EdgeInsets.only(top: 3),
                          child: pw.Text(
                            'Authorized Signatory',
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(
                              fontSize: 7.2,
                              fontWeight: pw.FontWeight.bold,
                              color: _ink900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildTaxSummaryTable({
    required List<_TaxGroup> groups,
    required bool isInterstate,
    required double sumTaxable,
    required double sumCgst,
    required double sumSgst,
    required double sumIgst,
    required double sumTotal,
    required pw.TextStyle monoStyle,
    required pw.TextStyle monoBoldStyle,
  }) {
    final thStyle = pw.TextStyle(
      fontSize: 6.4,
      fontWeight: pw.FontWeight.bold,
      color: _ink900,
    );
    final tdSmall = monoStyle.copyWith(fontSize: 6.6);
    final tdSmallBold = monoBoldStyle.copyWith(fontSize: 6.6);

    if (isInterstate) {
      return pw.Table(
        border: pw.TableBorder.all(color: _lightBorderColor, width: 0.6),
        columnWidths: const {
          0: pw.FlexColumnWidth(1.3),
          1: pw.FlexColumnWidth(1.2),
          2: pw.FlexColumnWidth(1.4),
          3: pw.FlexColumnWidth(1.2),
        },
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: _headerBg),
            children: [
              _taxCell('HSN/SAC', pw.TextAlign.left, thStyle),
              _taxCell('TAXABLE', pw.TextAlign.right, thStyle),
              _taxCell('IGST', pw.TextAlign.right, thStyle),
              _taxCell('TOTAL TAX', pw.TextAlign.right, thStyle),
            ],
          ),
          for (final g in groups)
            pw.TableRow(
              children: [
                _taxCell(
                  '${g.hsn} (${_qtyFormat.format(g.gstRate)}%)',
                  pw.TextAlign.left,
                  tdSmall,
                ),
                _taxCell(_inr(g.taxable), pw.TextAlign.right, tdSmall),
                _taxCell(
                  '${_qtyFormat.format(g.gstRate)}% ${_inr(g.igst)}',
                  pw.TextAlign.right,
                  tdSmall,
                ),
                _taxCell(_inr(g.igst), pw.TextAlign.right, tdSmallBold),
              ],
            ),
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: _totalBg),
            children: [
              _taxCell('TAX TOTAL', pw.TextAlign.right, thStyle),
              _taxCell(_inr(sumTaxable), pw.TextAlign.right, tdSmallBold),
              _taxCell(_inr(sumIgst), pw.TextAlign.right, tdSmallBold),
              _taxCell(_inr(sumTotal), pw.TextAlign.right, tdSmallBold),
            ],
          ),
        ],
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _lightBorderColor, width: 0.6),
      columnWidths: const {
        0: pw.FlexColumnWidth(1.2),
        1: pw.FlexColumnWidth(1.1),
        2: pw.FlexColumnWidth(1.35),
        3: pw.FlexColumnWidth(1.35),
        4: pw.FlexColumnWidth(1.1),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _headerBg),
          children: [
            _taxCell('HSN/SAC', pw.TextAlign.left, thStyle),
            _taxCell('TAXABLE', pw.TextAlign.right, thStyle),
            _taxCell('CGST', pw.TextAlign.right, thStyle),
            _taxCell('SGST', pw.TextAlign.right, thStyle),
            _taxCell('TOTAL TAX', pw.TextAlign.right, thStyle),
          ],
        ),
        for (final g in groups)
          pw.TableRow(
            children: [
              _taxCell(
                '${g.hsn} (${_qtyFormat.format(g.gstRate)}%)',
                pw.TextAlign.left,
                tdSmall,
              ),
              _taxCell(_inr(g.taxable), pw.TextAlign.right, tdSmall),
              _taxCell(
                '${_qtyFormat.format(g.gstRate / 2)}% ${_inr(g.cgst)}',
                pw.TextAlign.right,
                tdSmall,
              ),
              _taxCell(
                '${_qtyFormat.format(g.gstRate / 2)}% ${_inr(g.sgst)}',
                pw.TextAlign.right,
                tdSmall,
              ),
              _taxCell(
                _inr(g.cgst + g.sgst),
                pw.TextAlign.right,
                tdSmallBold,
              ),
            ],
          ),
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _totalBg),
          children: [
            _taxCell('TAX TOTAL', pw.TextAlign.right, thStyle),
            _taxCell(_inr(sumTaxable), pw.TextAlign.right, tdSmallBold),
            _taxCell(_inr(sumCgst), pw.TextAlign.right, tdSmallBold),
            _taxCell(_inr(sumSgst), pw.TextAlign.right, tdSmallBold),
            _taxCell(_inr(sumTotal), pw.TextAlign.right, tdSmallBold),
          ],
        ),
      ],
    );
  }

  static pw.Widget _th(String text, pw.TextAlign align) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: 6.4,
          fontWeight: pw.FontWeight.bold,
          color: _ink900,
        ),
      ),
    );
  }

  static pw.Widget _td(String text, pw.TextAlign align, pw.TextStyle style) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      child: pw.Text(text, textAlign: align, style: style),
    );
  }

  static pw.Widget _taxCell(
    String text,
    pw.TextAlign align,
    pw.TextStyle style,
  ) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3.5),
      child: pw.Text(text, textAlign: align, style: style),
    );
  }

  static pw.Widget _metaCell({
    required String label,
    required String value,
    required pw.TextStyle labelStyle,
    required pw.TextStyle valueStyle,
    bool borderRight = false,
    bool borderBottom = false,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      constraints: const pw.BoxConstraints(minHeight: 38),
      decoration: pw.BoxDecoration(
        border: pw.Border(
          right: borderRight
              ? const pw.BorderSide(color: _borderColor, width: 0.8)
              : pw.BorderSide.none,
          bottom: borderBottom
              ? const pw.BorderSide(color: _borderColor, width: 0.8)
              : pw.BorderSide.none,
        ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: labelStyle),
          pw.SizedBox(height: 2),
          pw.Text(value, style: valueStyle),
        ],
      ),
    );
  }

  static pw.Widget _summaryRow(
    String label,
    String value,
    pw.TextStyle labelStyle,
    pw.TextStyle valueStyle,
  ) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: labelStyle),
          pw.Text(value, style: valueStyle),
        ],
      ),
    );
  }

  static pw.Widget _bankRow(
    String label,
    String value,
    pw.TextStyle labelStyle,
    pw.TextStyle valueStyle,
  ) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 1.8),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 52,
            child: pw.Text(label, style: labelStyle),
          ),
          pw.Expanded(
            child: pw.Text(value, style: valueStyle),
          ),
        ],
      ),
    );
  }

  static pw.Widget _inlineField(
    String label,
    String value,
    pw.TextStyle labelStyle,
    pw.TextStyle valueStyle,
  ) {
    return pw.RichText(
      text: pw.TextSpan(
        children: [
          pw.TextSpan(text: label, style: labelStyle),
          pw.TextSpan(text: value, style: valueStyle),
        ],
      ),
    );
  }

  static Future<pw.MemoryImage?> _loadSignatureImage(String raw) async {
    if (raw.isEmpty) return null;
    try {
      if (raw.startsWith('data:image/')) {
        final commaIdx = raw.indexOf(',');
        if (commaIdx == -1) return null;
        final bytes = base64Decode(raw.substring(commaIdx + 1).trim());
        return pw.MemoryImage(bytes);
      }
      if (raw.startsWith('http://') || raw.startsWith('https://')) {
        final dio = Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 4),
            receiveTimeout: const Duration(seconds: 4),
            responseType: ResponseType.bytes,
          ),
        );
        final res = await dio.get<List<int>>(raw);
        final data = res.data;
        if (data != null && data.isNotEmpty) {
          return pw.MemoryImage(Uint8List.fromList(data));
        }
      }
    } catch (_) {
      // Missing/unreachable signature image falls back to blank signing space.
    }
    return null;
  }

  static String _inr(double v) => _inrFormat.format(v);

  static String _formatDateDdMmYyyy(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '–';
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw.length >= 10 ? raw.substring(0, 10) : raw;
    return DateFormat('dd-MM-yyyy').format(dt.toLocal());
  }

  static String _formatStateWithCode(String code, String name) {
    final resolvedName = name.isNotEmpty ? name : stateNameFromCode(code);
    if (code.isNotEmpty && resolvedName.isNotEmpty && resolvedName != code) {
      return '$code — $resolvedName';
    }
    if (code.isNotEmpty) return code;
    if (resolvedName.isNotEmpty) return resolvedName;
    return '';
  }

  static List<String> _extractTerms(
    Map<String, dynamic> doc,
    Map<String, dynamic> settings,
    Map<String, dynamic>? company,
  ) {
    final raw = doc['terms_and_conditions'] ??
        doc['terms'] ??
        settings['terms_and_conditions'] ??
        settings['sales_order_terms'] ??
        settings['invoice_terms'] ??
        company?['terms_and_conditions'] ??
        company?['terms'];
    if (raw == null) return const [];
    if (raw is List) {
      return raw
          .map((e) => e.toString().trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    final text = raw.toString().trim();
    if (text.isEmpty) return const [];
    return text
        .split(RegExp(r'\r?\n'))
        .map((line) => line.replaceFirst(RegExp(r'^\d+[\.\)]\s*'), '').trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  static Map<String, dynamic> _asMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return const {};
  }

  static String _clean(dynamic v, {String fallback = ''}) {
    final s = v?.toString().trim() ?? '';
    return s.isEmpty ? fallback : s;
  }

  static String _firstNonEmpty(List<dynamic> candidates, {String fallback = ''}) {
    for (final c in candidates) {
      final s = c?.toString().trim() ?? '';
      if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
    }
    return fallback;
  }

  static List<String> _uniqueNonEmpty(List<dynamic> candidates) {
    final seen = <String>{};
    final out = <String>[];
    for (final c in candidates) {
      final s = c?.toString().trim() ?? '';
      if (s.isEmpty || s.toLowerCase() == 'null') continue;
      if (seen.add(s.toLowerCase())) out.add(s);
    }
    return out;
  }

  static String _amountToIndianWords(double amount) {
    final safe = amount.isFinite ? amount.abs() : 0.0;
    final rupees = safe.floor();
    final paise = ((safe - rupees) * 100).round();

    final buf = StringBuffer('Rupees ');
    buf.write(rupees == 0 ? 'Zero' : _intToIndianWords(rupees));
    if (paise > 0) {
      buf.write(' and ${_intToIndianWords(paise)} Paise');
    }
    buf.write(' Only');
    return buf.toString();
  }

  static String _intToIndianWords(int n) {
    const ones = [
      '',
      'One',
      'Two',
      'Three',
      'Four',
      'Five',
      'Six',
      'Seven',
      'Eight',
      'Nine',
      'Ten',
      'Eleven',
      'Twelve',
      'Thirteen',
      'Fourteen',
      'Fifteen',
      'Sixteen',
      'Seventeen',
      'Eighteen',
      'Nineteen',
    ];
    const tens = [
      '',
      '',
      'Twenty',
      'Thirty',
      'Forty',
      'Fifty',
      'Sixty',
      'Seventy',
      'Eighty',
      'Ninety',
    ];

    String twoDigits(int v) {
      if (v < 20) return ones[v];
      final t = tens[v ~/ 10];
      final o = ones[v % 10];
      return o.isEmpty ? t : '$t $o';
    }

    String threeDigits(int v) {
      final h = v ~/ 100;
      final rem = v % 100;
      if (h == 0) return twoDigits(rem);
      if (rem == 0) return '${ones[h]} Hundred';
      return '${ones[h]} Hundred ${twoDigits(rem)}';
    }

    final parts = <String>[];
    var rem = n;
    final crore = rem ~/ 10000000;
    rem %= 10000000;
    final lakh = rem ~/ 100000;
    rem %= 100000;
    final thousand = rem ~/ 1000;
    rem %= 1000;

    if (crore > 0) parts.add('${_intToIndianWords(crore)} Crore');
    if (lakh > 0) parts.add('${twoDigits(lakh)} Lakh');
    if (thousand > 0) parts.add('${twoDigits(thousand)} Thousand');
    if (rem > 0) parts.add(threeDigits(rem));
    return parts.join(' ');
  }
}

class _LineRow {
  final int index;
  final String description;
  final String hsn;
  final double qty;
  final String unit;
  final double rate;
  final double discPct;
  final double taxable;
  final double gstRate;
  final double amount;

  const _LineRow({
    required this.index,
    required this.description,
    required this.hsn,
    required this.qty,
    required this.unit,
    required this.rate,
    required this.discPct,
    required this.taxable,
    required this.gstRate,
    required this.amount,
  });
}

class _TaxGroup {
  final String hsn;
  final double gstRate;
  double taxable = 0;
  double cgst = 0;
  double sgst = 0;
  double igst = 0;

  _TaxGroup({required this.hsn, required this.gstRate});
}
