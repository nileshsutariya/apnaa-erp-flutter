import '../constants/indian_states.dart';
import '../utils/formatters.dart';

class ParsedGstin {
  final String gstin;
  final String? stateCode;
  final String? pan;
  final bool validFormat;
  final bool validChecksum;

  const ParsedGstin({
    required this.gstin,
    this.stateCode,
    this.pan,
    required this.validFormat,
    required this.validChecksum,
  });
}

class ErpLineInput {
  final String? itemId;
  final String? itemLabel;
  final String? unitId;
  final String? unitLabel;
  final bool unitAllowDecimal;
  final double quantity;
  final double rate;
  final double discountPercent;
  final double gstRate;
  final String? batchNo;
  final String? mfgDate;
  final String? expiryDate;
  final List<String> serialNumbers;
  final bool trackInventory;
  final bool trackBatch;
  final bool trackSerial;
  final bool trackExpiry;
  final String stockManagementType;
  final int? shelfLifeDays;
  final double conversionFactor;

  const ErpLineInput({
    this.itemId,
    this.itemLabel,
    this.unitId,
    this.unitLabel,
    this.unitAllowDecimal = true,
    this.quantity = 0,
    this.rate = 0,
    this.discountPercent = 0,
    this.gstRate = 0,
    this.batchNo,
    this.mfgDate,
    this.expiryDate,
    this.serialNumbers = const [],
    this.trackInventory = true,
    this.trackBatch = false,
    this.trackSerial = false,
    this.trackExpiry = false,
    this.stockManagementType = 'normal',
    this.shelfLifeDays,
    this.conversionFactor = 1.0,
  });
}

class ErpValidators {
  ErpValidators._();

  static final RegExp _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final RegExp _panRe = RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$');
  static final RegExp _ifscRe = RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$');
  static final RegExp _phoneRe = RegExp(r'^[+\d][\d\s-]{7,18}\d$');
  static final RegExp _gstinRe =
      RegExp(r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$');
  static const String _checksumChars = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';

  static bool isValidEmail(String? val) {
    final s = (val ?? '').trim();
    return s.isEmpty || _emailRe.hasMatch(s);
  }

  static bool isValidPhone(String? val) {
    final s = (val ?? '').trim();
    return s.isEmpty || _phoneRe.hasMatch(s);
  }

  static bool isValidPan(String? val) {
    final s = (val ?? '').trim().toUpperCase();
    return s.isEmpty || _panRe.hasMatch(s);
  }

  static bool isValidIfsc(String? val) {
    final s = (val ?? '').trim().toUpperCase();
    return s.isEmpty || _ifscRe.hasMatch(s);
  }

  static String normalizeGstin(String? raw) {
    final cleaned =
        (raw ?? '').toUpperCase().replaceAll(RegExp(r'[^0-9A-Z]'), '');
    return cleaned.length > 15 ? cleaned.substring(0, 15) : cleaned;
  }

  static bool isValidGstinChecksum(String gstin) {
    if (!_gstinRe.hasMatch(gstin)) return false;
    var sum = 0;
    for (var i = 0; i < 14; i++) {
      final pos = _checksumChars.indexOf(gstin[i]);
      if (pos == -1) return false;
      final factor = i % 2 == 0 ? 1 : 2;
      final product = pos * factor;
      sum += (product ~/ 36) + (product % 36);
    }
    final checkIndex = (36 - (sum % 36)) % 36;
    return _checksumChars[checkIndex] == gstin[14];
  }

  static ParsedGstin parseGstin(String? rawValue) {
    final cleaned = (rawValue ?? '').toUpperCase().replaceAll(RegExp(r'[^0-9A-Z]'), '');
    final gstin = cleaned.length > 15 ? cleaned.substring(0, 15) : cleaned;
    final rawState = gstin.length >= 2 ? gstin.substring(0, 2) : null;
    final stateCode =
        rawState != null && kIndianStateCodes.contains(rawState) ? rawState : null;
    final rawPan = gstin.length >= 12 ? gstin.substring(2, 12) : null;
    final pan = rawPan != null && _panRe.hasMatch(rawPan) ? rawPan : null;
    final validFormat =
        gstin.length == 15 && _gstinRe.hasMatch(gstin) && stateCode != null;
    final validChecksum = validFormat && isValidGstinChecksum(gstin);

    return ParsedGstin(
      gstin: gstin,
      stateCode: stateCode,
      pan: pan,
      validFormat: validFormat,
      validChecksum: validChecksum,
    );
  }

  static String? validateGstinValue(String? raw) {
    final s = (raw ?? '').trim();
    if (s.isEmpty) return null;
    final parsed = parseGstin(s);
    if (parsed.gstin.length != 15 || !parsed.validFormat) {
      return 'GSTIN must be a valid 15-character format (e.g. 24AAACP1234A1Z5).';
    }
    if (!parsed.validChecksum) {
      return 'GSTIN checksum digit is invalid — please verify the 15-character GSTIN.';
    }
    return null;
  }

  /// Mirrors StorePartyRequest bank-detail pairing validation.
  static String? validateBankDetails({
    String? accountName,
    String? bankName,
    String? accountNumber,
    String? ifscCode,
  }) {
    final hasAny = [accountName, bankName, accountNumber, ifscCode]
        .any((v) => v != null && v.trim().isNotEmpty);
    if (!hasAny) return null;

    final acc = (accountNumber ?? '').trim();
    final ifsc = (ifscCode ?? '').trim().toUpperCase();
    if (acc.isEmpty) {
      return 'Bank account number is required when entering bank details.';
    }
    if (acc.length > 34) {
      return 'Bank account number cannot exceed 34 characters.';
    }
    if (ifsc.isEmpty || ifsc.length != 11 || !_ifscRe.hasMatch(ifsc)) {
      return 'Valid 11-character IFSC code (e.g. SBIN0001234) is required when entering bank details.';
    }
    return null;
  }

  /// Mirrors useDocDate + DateWithinFinancialYear.
  static String? validateDocDateInFy({
    required String? docDate,
    String? fyStartIso,
    String? fyEndIso,
    String label = 'Document date',
  }) {
    if (docDate == null || docDate.trim().isEmpty) {
      return '$label is required.';
    }
    final start = ErpFormat.toLocalYmd(fyStartIso);
    final end = ErpFormat.toLocalYmd(fyEndIso);
    if (start == null || end == null) {
      return 'Please select an active Financial Year first.';
    }
    if (docDate.compareTo(start) < 0 || docDate.compareTo(end) > 0) {
      return '$label must be between $start and $end for the active financial year.';
    }
    return null;
  }

  static bool isWholeNumber(double value) =>
      value.isFinite && (value - value.round()).abs() <= 0.00001;

  /// Mirrors validateOrderLines + ValidatesBatchTrackedItems + StoreDeliveryChallanRequest.
  static String? validateDocumentLines(
    List<ErpLineInput> lines, {
    bool requireRate = true,
    bool requireUnit = true,
    bool allowDiscount = true,
    bool allowGst = true,
    bool isInward = false,
    bool requireSerials = true,
  }) {
    final active = lines.where((l) => (l.itemId ?? '').isNotEmpty).toList();
    if (active.isEmpty) {
      return 'Add at least one item line.';
    }

    final seenSerialsByItem = <String, Set<String>>{};

    for (var i = 0; i < active.length; i++) {
      final l = active[i];
      final rowNum = i + 1;
      final name = (l.itemLabel != null && l.itemLabel!.isNotEmpty) ? l.itemLabel! : 'item';

      if (requireUnit && (l.unitId == null || l.unitId!.isEmpty)) {
        return 'Line $rowNum: please select a unit.';
      }
      if (!l.quantity.isFinite || l.quantity <= 0) {
        return 'Line $rowNum: quantity must be greater than zero.';
      }
      if (!l.unitAllowDecimal && !isWholeNumber(l.quantity)) {
        final unitTxt = (l.unitLabel != null && l.unitLabel!.isNotEmpty)
            ? ' (${l.unitLabel})'
            : '';
        return 'Line $rowNum: unit$unitTxt does not allow decimal quantities. Enter a whole number.';
      }
      if (requireRate && (!l.rate.isFinite || l.rate < 0)) {
        return 'Line $rowNum: rate cannot be negative.';
      }
      if (allowDiscount && (l.discountPercent < 0 || l.discountPercent > 100)) {
        return 'Line $rowNum: discount % must be between 0 and 100.';
      }
      if (allowGst && (l.gstRate < 0 || l.gstRate > 100)) {
        return 'Line $rowNum: GST % must be between 0 and 100.';
      }

      if (!l.trackInventory) continue;

      final isBatch = l.trackBatch ||
          l.stockManagementType == 'batch' ||
          l.stockManagementType == 'lot';
      final isSerial = l.trackSerial || l.stockManagementType == 'serial';

      if (isBatch && (l.batchNo == null || l.batchNo!.trim().isEmpty)) {
        return 'Line $rowNum: Batch / Lot # is required for "$name".';
      }

      if (isInward && l.trackExpiry && (l.expiryDate == null || l.expiryDate!.trim().isEmpty)) {
        final hasShelfAuto = l.shelfLifeDays != null &&
            l.shelfLifeDays! > 0 &&
            l.mfgDate != null &&
            l.mfgDate!.trim().isNotEmpty;
        if (!hasShelfAuto) {
          return 'Line $rowNum: Expiry date is required for "$name" (or MFG date with shelf life).';
        }
      }

      if (isSerial) {
        final baseQty = l.quantity * (l.conversionFactor > 0 ? l.conversionFactor : 1.0);
        final expectedCount = baseQty.round();
        if ((baseQty - expectedCount).abs() > 0.001 || expectedCount <= 0) {
          return 'Line $rowNum: Quantity for serial-tracked "$name" must be a whole number (>= 1).';
        }

        final cleanSerials = l.serialNumbers.map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
        final unique = cleanSerials.toSet();
        if (unique.length != cleanSerials.length) {
          return 'Line $rowNum: "$name" contains duplicate serial numbers.';
        }

        if ((requireSerials || cleanSerials.isNotEmpty) && unique.length != expectedCount) {
          return 'Line $rowNum: "$name" requires exactly $expectedCount serial number(s); currently ${unique.length} selected.';
        }

        final itemSet = seenSerialsByItem.putIfAbsent(l.itemId!, () => <String>{});
        for (final sn in unique) {
          if (itemSet.contains(sn)) {
            return 'Line $rowNum: Serial number "$sn" for "$name" is already selected on another line.';
          }
          itemSet.add(sn);
        }
      }
    }

    return null;
  }

  /// Mirrors CashBankVouchersPage bill allocation cap.
  static String? validateVoucherAllocations({
    required double voucherAmount,
    required List<double> allocationAmounts,
  }) {
    if (voucherAmount <= 0) {
      return 'Voucher amount must be greater than zero.';
    }
    var sum = 0.0;
    for (final amt in allocationAmounts) {
      if (amt <= 0) {
        return 'Each bill allocation amount must be greater than zero.';
      }
      sum += amt;
    }
    if (sum > voucherAmount + 0.01) {
      return 'Allocated amount (${ErpFormat.currency(sum)}) cannot exceed voucher amount (${ErpFormat.currency(voucherAmount)}).';
    }
    return null;
  }

  /// Mirrors JournalVouchersPage balanced Dr = Cr check.
  static String? validateJournalLines(List<({String? accountId, double debit, double credit})> lines) {
    if (lines.length < 2) {
      return 'Add at least 2 journal lines (Debit and Credit).';
    }
    var totalDr = 0.0;
    var totalCr = 0.0;
    for (var i = 0; i < lines.length; i++) {
      final l = lines[i];
      if (l.accountId == null || l.accountId!.isEmpty) {
        return 'Line ${i + 1}: Please select an account.';
      }
      if (l.debit < 0 || l.credit < 0) {
        return 'Line ${i + 1}: Debit/Credit cannot be negative.';
      }
      if (l.debit > 0 && l.credit > 0) {
        return 'Line ${i + 1}: Enter either Debit or Credit, not both.';
      }
      if (l.debit == 0 && l.credit == 0) {
        return 'Line ${i + 1}: Enter a Debit or Credit amount.';
      }
      totalDr += l.debit;
      totalCr += l.credit;
    }
    if ((totalDr - totalCr).abs() > 0.01) {
      return 'Journal entry is not balanced: Debit (${ErpFormat.currency(totalDr)}) must equal Credit (${ErpFormat.currency(totalCr)}).';
    }
    return null;
  }

  /// Mirrors StoreItemRequest service vs inventory guard.
  static String? validateItemConfig({
    required String itemType,
    required bool trackInventory,
    double? altConversionFactor,
    double gstRate = 0,
    double cessRate = 0,
  }) {
    if (itemType == 'service' && trackInventory) {
      return 'Services cannot track inventory. Set item type to "goods" or disable inventory tracking.';
    }
    if (altConversionFactor != null && altConversionFactor <= 0) {
      return 'Alternate unit conversion factor must be greater than zero.';
    }
    if (gstRate < 0 || gstRate > 100) {
      return 'GST rate must be between 0 and 100.';
    }
    if (cessRate < 0 || cessRate > 100) {
      return 'Cess rate must be between 0 and 100.';
    }
    return null;
  }
}
