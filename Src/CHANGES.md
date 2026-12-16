# UAE E-Invoicing – Aditum / Complyance changes

The payload and API code are now built for Complyance and Aditum's services-only business. The job queue, log, status and page structure are unchanged.

## New objects
| Object | Purpose |
|---|---|
| Codeunit 50212 "I2I E-Inv. Data Helper" | Shared lookups: copies posted/unposted documents to temp Sales Header/Line, currency and AED rate (L02–L04), Peppol ID, emirate, SAC, item type, payment means, credit-note reason |
| Enum 50216 "I2I Credit Note Reason" | The 6 BTAE-03 values Complyance accepts |
| TableExt 50219 / PageExt 50230 "Reason Code(s)" | Links each Reason Code to a credit-note reason (C07.1 fallback – Reason Code can't be lengthened) |

## Rewritten
- **Cod50100 JSON Builder**: Builds the Complyance Unify envelope (`country`, `environment`, `purpose`, `source`, `documentType`, `payload`), with the payload using GETS paths. Supports G/L Account, Item, Resource and Charge (Item) lines, non-UAE buyers, S/Z/E/O, the AED rate and AED amounts. Payment means are sent on invoices only, the credit-note reason comes from the Reason Code, and every new setup field is used. Line IDs are a running number.
- **Cod50203 Validator**: Lists every missing value in one message. Removes the goods-only, UAE-only and TRN-mandatory checks. Checks are now buyer registration type + number (mandatory), Peppol ID (stored, or derived from a UAE TRN), VAT clause on Z/E/O, Due Date + payment means + IBAN on invoices, and Reason Code + applies-to on credit memos. New `CheckBeforePosting` (L01, L12, L13).
- **Cod50210 Posting Validator** (was commented out): Blocks posting on L01/L12/L13 and sets E-Invoice Status = Open after posting. Both respect Go-Live Date and Auto-Send.
- **Cod50209 API Client**: Bearer API key (stored in the old Client Secret slot) plus `new-api: true`. `POST /api/v3/unify` and `GET /api/v3/documents/{id}?type=sales`. The OAuth token and event-queue code are removed.
- **Cod50205 Doc. Processor**: Handles 200 (documentId → Transmission ID), validate-mode 200 (valid true/false), and 422 (errors as `getsPath: message`).
- **Cod50206 Report Job**: Polls the status of accepted documents until `isTerminal`.

## Fixes
- **Cod50102 Sender**: `if Setup.Get() then exit;` meant nothing was ever sent. It's now `if not Setup.Get()`.
- **Status enum**: New value 6 `Validated` (validate-mode result). The posted pages' Reset to Open action now also works on it.
- **Setup**: New fields 9 `Purpose` (invoicing / validate) and 10 `Source`. The page shows the API Key, Purpose, Source, Go-Live Date and Auto-Send, and hides Client ID and Token Expires At.

## Setup before the first test
1. In E-Invoice Setup, set Environment = STAGE or UAT (sends `sandbox`), Purpose = validate, and enter the sandbox API Key. Base URL can stay blank.
2. On Company Information (E-Invoicing tab), fill in Peppol ID (`0235:<TIN>`), Registration Type = TL, Trade Lic. Iss. Authority, Registration No., County (emirate), and Tax Currency = AED.
3. Add a Currency Exchange Rate for AED (3.6725 per USD) and tick Fixed Rate.
4. On each Customer, fill in Peppol ID, Registration Type, Registration Number and the authority (for TL).
5. On each Payment Method, set Payment Means Code (30). On each Reason Code, set Credit Note Reason.
6. On each VAT Posting Setup, set Tax Category S/Z/E/O. For Z/E/O, add a VAT Clause whose Code is the VATEX code and whose Description is the reason text.
7. Make sure every G/L sales line has a Unit of Measure whose International Standard Code is filled (e.g. C62). Fill in the SAC Code on G/L Accounts (optional).
8. Post a test invoice. The SEND job submits it in validate mode; read the result in the E-Invoice Log. Switch Purpose to invoicing once it passes.

## Still to confirm with Complyance
- Field paths that came from the workbook rather than the live dictionary: `header.documentId`, `header.issueTime`, `header.invoicePeriod.*`, `lineItems[].price.*`, `lineItems[].description`, `sellerItemCode`, `extensions.ae_lineAmountInAED`/`ae_vatLineAmountInAED`, `supportingDocuments[]`, `payment.paymentMeans[].remittanceInfo`, and `creditTransferInfo.*` names. Validate mode will show any that are wrong.
- Whether the payload mapping in Complyance's Payload Manager is GETS-native (the payload is sent in GETS shape).
- The document `state` values. Terminal states containing fail/reject/error/invalid/cancel are treated as Failed; all other terminal states are treated as Processed.
- OP-09: what to send for non-UAE funds (stateOrProvince, registration).
