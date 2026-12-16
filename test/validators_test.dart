import 'package:flutter_test/flutter_test.dart';
import 'package:apnaa_erp/core/validators/erp_validators.dart';

void main() {
  group('GSTIN & PAN & IFSC validation', () {
    test('extracts state and PAN and verifies checksum for valid GSTIN', () {
      // 27AAPFU0939F1ZV is a classic valid Mod-36 GSTIN format example
      final parsed = ErpValidators.parseGstin('27aapfu0939f1zv');
      expect(parsed.gstin, '27AAPFU0939F1ZV');
      expect(parsed.stateCode, '27');
      expect(parsed.pan, 'AAPFU0939F');
      expect(parsed.validFormat, isTrue);
      expect(parsed.validChecksum, isTrue);
      expect(ErpValidators.validateGstinValue('27AAPFU0939F1ZV'), isNull);
    });

    test('rejects invalid GSTIN checksum', () {
      expect(ErpValidators.validateGstinValue('27AAPFU0939F1Z0'), isNotNull);
    });

    test('requires both account number and IFSC when any bank detail is given', () {
      expect(
        ErpValidators.validateBankDetails(bankName: 'HDFC', accountNumber: '', ifscCode: ''),
        isNotNull,
      );
      expect(
        ErpValidators.validateBankDetails(
          bankName: 'HDFC',
          accountNumber: '1234567890',
          ifscCode: 'HDFC0001234',
        ),
        isNull,
      );
    });
  });

  group('Financial Year Date & Document Line validations', () {
    test('rejects dates outside active FY', () {
      expect(
        ErpValidators.validateDocDateInFy(
          docDate: '2024-03-31',
          fyStartIso: '2025-04-01',
          fyEndIso: '2026-03-31',
        ),
        isNotNull,
      );
      expect(
        ErpValidators.validateDocDateInFy(
          docDate: '2025-05-10',
          fyStartIso: '2025-04-01',
          fyEndIso: '2026-03-31',
        ),
        isNull,
      );
    });

    test('validates serial count and cross-line duplicates on outward docs', () {
      final mismatch = ErpValidators.validateDocumentLines(
        const [
          ErpLineInput(
            itemId: 'item-1',
            itemLabel: 'Phone',
            unitId: 'u1',
            quantity: 2,
            trackSerial: true,
            serialNumbers: ['SN1'],
          ),
        ],
        requireRate: false,
        requireSerials: true,
      );
      expect(mismatch, contains('requires exactly 2 serial number(s)'));

      final duplicateAcrossLines = ErpValidators.validateDocumentLines(
        const [
          ErpLineInput(
            itemId: 'item-1',
            itemLabel: 'Phone',
            unitId: 'u1',
            quantity: 1,
            trackSerial: true,
            serialNumbers: ['SN1'],
          ),
          ErpLineInput(
            itemId: 'item-1',
            itemLabel: 'Phone',
            unitId: 'u1',
            quantity: 1,
            trackSerial: true,
            serialNumbers: ['SN1'],
          ),
        ],
        requireRate: false,
        requireSerials: true,
      );
      expect(duplicateAcrossLines, contains('already selected on another line'));
    });

    test('blocks service items with inventory tracking', () {
      expect(
        ErpValidators.validateItemConfig(itemType: 'service', trackInventory: true),
        isNotNull,
      );
    });

    test('enforces voucher allocation cap and balanced journal entries', () {
      expect(
        ErpValidators.validateVoucherAllocations(
          voucherAmount: 1000,
          allocationAmounts: [600, 500],
        ),
        isNotNull,
      );
      expect(
        ErpValidators.validateJournalLines([
          (accountId: 'a1', debit: 500, credit: 0),
          (accountId: 'a2', debit: 0, credit: 400),
        ]),
        isNotNull,
      );
      expect(
        ErpValidators.validateJournalLines([
          (accountId: 'a1', debit: 500, credit: 0),
          (accountId: 'a2', debit: 0, credit: 500),
        ]),
        isNull,
      );
    });
  });
}
