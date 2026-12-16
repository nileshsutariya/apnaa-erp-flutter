# Apnaa ERP — Flutter Mobile Application

Complete cross-platform Flutter mobile client for **Apnaa ERP** (`https://erp.apnaa.in/api/v1`), implementing full validation parity with the React web application and a clean Material 3 mobile-first UI.

## Architecture
- **State Management:** `flutter_riverpod` (`AuthNotifier` with multi-tenant, multi-company & financial-year context switching)
- **Networking & Context Headers:** `dio` (`ApiClient`) automatically attaching `Authorization: Bearer`, `X-Tenant-Id`, `X-Company-Id`, `X-Financial-Year-Id`, `X-Branch-Id`, handling `401` logout, `402` subscription/trial expiry banners, and Laravel `422` field-level validation formatting.
- **Persistence:** `flutter_secure_storage` (Bearer token) + `shared_preferences` (active tenant, company, FY, branch).
- **PDF Printing & Sharing:** `pdf` + `printing` (`A4PdfBuilder`) for A4 invoices, orders, quotations, delivery challans, purchase bills, and credit/debit notes.

## Modules Implemented
1. **Authentication & Onboarding:** Login, 14-day Trial Signup, First Company & FY Bootstrap with GSTIN Auto-fill (`/gstin/lookup`).
2. **Dashboard:** Period filter (`current_month`, `last_month`, `quarter`, `fy`), hide/show privacy toggle, KPI cards, Monthly Sales vs Purchase chart (`fl_chart`), Quick Actions, Low Stock alerts, Recent Activity.
3. **Sales & Dispatch:**
   - **Sales Invoices:** List, status filters, Detail view (Post, Cancel with reason, Generate IRN, Generate e-Way Bill, A4 PDF), Create/Edit with Customer Outstanding banner, Item Pricing Insights, CGST+SGST vs IGST split, Discounts, Round-off, and immediate Payment Received validation.
   - **Delivery Challans:** Pre-invoice dispatch with **In-Stock Serial Selector** (fetched from `/items/{id}/serials`), whole-number quantity validation, and cross-line duplicate serial blocking.
   - **Sales Quotations, Sales Orders & Sales Returns (Credit Notes):** Full lifecycle + Convert Quotation -> Order -> Invoice + A4 PDF.
4. **Purchase & Payables:**
   - **Purchase Bills:** Vendor Invoice # & Date validation, Reverse Charge (RCM), inward Batch / Mfg / Expiry / Serial entry.
   - **Purchase Orders & Purchase Returns (Debit Notes):** Confirm PO -> Convert to Purchase Bill, outward serial/batch validation.
5. **Masters:** Parties (with GSTIN Mod-36 checksum, PAN, State, Credit Limit & Bank-detail pairing validation), Items (Service vs Inventory guard, Normal/Batch/Lot/Serial), Chart of Accounts, Account Groups, Godowns, Units of Measure, Item Categories & Groups.
6. **Finance & Banking:** Receipts / Payments / Contra with Bill-wise Open Bills allocation cap, Balanced `Dr == Cr` Journal Vouchers, Cash & Bank Accounts, Cheque / PDC Register (Clear/Bounce with reason), Bank Reconciliation.
7. **Inventory:** Stock Transfers (source != destination godown + outward serial/batch checks), Stock Adjustments, Opening Stock Entry, Serial / IMEI Lookup.
8. **Manufacturing, Payroll, Governance, Reports & Settings:** BOMs, Production Vouchers, Job Work Orders/Receipts, Employees & Payroll Runs, Maker-Checker Approval Inbox, 28+ Financial/Inventory/GST Reports (`GSTR-1`, `GSTR-3B`, `HSN Summary`), Company/FY Switcher, Voucher Series, Team Users & Subscription status.

## Running Locally (requires Flutter SDK >= 3.3)
```bash
cd erp-flutter
flutter create . --platforms=android,ios
flutter pub get
flutter analyze
flutter test
flutter run
```
Optional custom API endpoint:
```bash
flutter run --dart-define=API_BASE_URL=https://erp.apnaa.in/api/v1
```
