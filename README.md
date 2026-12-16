# UAE E-Invoicing for Business Central

Business Central 29.1 extension (Intwo, client Aditum) that sends posted sales invoices and credit notes to the UAE e-invoicing system (PINT AE) through **Complyance GETS**, and keeps the ASP and FTA status in Business Central.

## Overview

```mermaid
flowchart TD
    A[Sales document<br/>Invoice / Order / Credit Memo / Return Order] --> B[Validate E-Invoice]
    B -->|errors| A
    B -->|passed| C[Post]
    C -->|posting check: validated, unchanged, rules OK| D[Posted document<br/>ASP Status = Open]
    D --> E[Job queue SEND<br/>or Send E-Invoice Now]
    E --> F[Build PINT AE JSON]
    F --> G[POST to Complyance]
    G -->|accepted| H[ASP Status = In Progress<br/>Complyance Document ID stored]
    G -->|validation errors| I[ASP Status = Validation Error / Failed]
    G -->|HTTP / network problem| J[ASP Status = Technical Error]
    H --> K[Job queue REPORT<br/>or Check Status]
    K --> L{Complyance state}
    L -->|not final| K
    L -->|final_valid| M[ASP Status = Accepted<br/>FTA Status = Accepted]
    L -->|final_invalid / rejected| N[ASP Status = Failed / Rejected<br/>FTA Status = Rejected]
    I --> O[Fix data, Reset to Open, send again]
    J --> O
    N --> O
    O --> E
```

## 1. Before posting: the sales document

1. **Create the document**: Sales Invoice, Sales Order, Sales Credit Memo or Sales Return Order.
2. **Fill the e-invoicing fields.** Fields with a red asterisk are needed:
   - **Transaction Type**: decides the PINT AE modifiers (see section 5).
   - **Payment Method Code**, **Due Date**, and the bill-to address.
   - **Credit memos and return orders**: **Reason Code** and **Applies-to Doc. No.** (the invoice being corrected).
   - **Continuous Supply**: **Invoicing Period Start/End Date** and **Billing Frequency**, plus the **Billing Frequency Note** when the frequency is Others.
   - **Export**: Ship-to Address, City and Country.
3. **Check the Transaction Type straight away.** When the user picks a Transaction Type, or changes the Billing Frequency, the choice is checked against the document. A wrong choice is **cleared** and a message explains which type to use.
4. **Validate E-Invoice** (Home tab):
   - Runs the full check: seller, buyer, lines, totals, Transaction Type rules.
   - Errors are listed with the field, the PINT AE term and how to fix them.
   - When it passes, **E-Invoice Validated** is ticked and a fingerprint of the header and lines is saved.
5. **Post.** Posting is blocked when:
   - the document was not validated, or
   - it was changed after validation (the fingerprint differs), or
   - the full check fails again.

   Release/Reopen and printing do not count as changes. Preview Posting is not blocked.
   **Correct** and **Cancel** on a posted invoice create the credit memo and post it at once. That credit memo is marked validated automatically, but the full check still runs.

Only documents inside the e-invoicing scope are checked: Setup **Enabled**, and Posting Date on or after the **Go-Live Date** (or the **Test Start Date** in STAGE/UAT).

## 2. After posting: sending

1. **The posted document is in scope.** Posting sets **ASP Status = Open** on the posted invoice or credit memo.
2. **Send.** Sending happens in one of two ways:
   - **Automatically**: job queue entry **I2I Send E-Invoices** (parameter `SEND`), created from E-Invoice Setup > **Create Job Queue Entries**.
   - **Manually**: **Send E-Invoice Now** on the posted document.
3. **Build the JSON** (codeunit *I2I E-Inv. JSON Builder*). It builds the Complyance GETS envelope:
   - `country`, `environment`, `purpose`, `source`
   - `documentType` (base `tax_invoice` / `credit_note` + modifiers from the Transaction Type)
   - `payload` with header, parties (seller, buyer, delivery), lines, tax totals, totals, payment and UAE extensions
4. **Call Complyance** (codeunit *I2I E-Invoice API Client*). It sends `POST` to the Base URL with the API key of the selected environment.
5. **Record the result:**
   - **Accepted:** ASP Status becomes **In Progress**, and the **Complyance Document ID** is stored.
   - **Rejected by Complyance validation:** ASP Status becomes **Validation Error / Failed**, and the errors are stored on the E-Invoice.
   - **HTTP or network problem:** ASP Status becomes **Technical Error**, with a plain-English explanation (firewall, API key, mapping not found, ...).

Every step is written to the document's **Log Entries** (request, response, report payload).

## 3. After sending: status and FTA result

1. **Check the status.** This happens in one of two ways:
   - **Automatically**: job queue entry **I2I Check E-Invoice Status** (parameter `REPORT`).
   - **Manually**: **Check Status** on the E-Invoice or the posted document.
2. **BC asks Complyance for the document:** `GET /api/v3/documents/{id}?type=sales`.
3. **BC reads the answer.** It takes the state (`final_valid`, `final_invalid`, ...), the government status, the FTA response code and the validation steps.
4. **BC updates the two statuses:**

| Status | Meaning | Values |
|---|---|---|
| **ASP Status** | Where the document is at Complyance | Open, In Progress, Accepted, Failed, Technical Error, Validation Error, Rejected |
| **FTA Status** | What the tax authority answered | Submitted, Acknowledged (AB), Accepted (AP / APPROVED), Rejected (RE) |

5. **Keep the evidence.** The full answer is kept as Response JSON, and the PINT AE invoice XML as the Report Payload.

## 4. Fixing and resending

1. Open the E-Invoice (or **Log Entries**) to see what failed.
2. Fix the data: customer card, Company Information, VAT setup, or the document fields.
3. Run **Revalidate E-Invoice** on the posted document.
4. Run **Reset E-Invoice to Open**. This clears the FTA Status.
5. Send again, with the job queue or **Send E-Invoice Now**.

## 5. Transaction Type rules

The **Transaction Type** decides the PINT AE modifiers. Its **E-Invoicing Code** is the 8-digit flag string, and **Out of Scope** is a separate tick.

| Code | E-Invoicing Code | Out of Scope | Complyance document type |
|---|---|---|---|
| STANDARD | 00000000 | | 380 / 381 |
| OOS | (blank) | ✓ | 480 / 81 |
| EXPORT | 00000001 | | 380 + export |
| FREE_TRADE | 10000000 | | 380 + free_trade_zone |
| CONT_SUP | 00001000 | | 380 + continuous_supply |

Flag positions: 1 Free Trade Zone, 2 Deemed Supply, 3 Margin Scheme, 4 Summary, 5 Continuous Supply, 6 Disclosed Agent, 7 E-Commerce, 8 Export.

**Rules checked** (from the *Modifier based validations* sheet):

| Type | Blocked when |
|---|---|
| Standard | every line is Exempt (E) or Out of Scope (O): use OOS |
| Out of Scope | any line is Standard (S) or Zero rated (Z), or any line has VAT, or Export is also selected |
| Export | Ship-to Country is blank or the UAE, or the customer is in the UAE, or any line is not Zero rated (Z) |
| Free Trade Zone | any line is a service, or the customer has no 15-digit TRN (Beneficiary ID) |
| Continuous Supply | Invoicing Period Start/End Date or Billing Frequency is missing, or End Date is before Start Date, or Billing Frequency is Others without a note |

A credit memo takes the Transaction Type of the invoice it corrects (Applies-to Doc. No.).

**Buyer Peppol ID:**
- A customer with its own Peppol ID uses it.
- Otherwise an **Export** uses the **Exports Peppol ID** (`0235:9900000099`).
- Every other document uses the **Domestic Peppol ID** (`0235:9900000098`), also for a foreign buyer that is not an export.

## 6. Setup

| Where | What |
|---|---|
| **E-Invoice Setup** | Enabled, Environment (STAGE / UAT / PROD), Base URL, API key (Edit API Key > Done Editing), Source Name/Version, Go-Live Date, Test Start Date, Default Unit Code, Nest Payload, Send Item Type, **Test Connection**, **Create Job Queue Entries** |
| **Company Information** | TRN, emirate, trade licence (TL) and authority, Domestic and Exports Peppol ID |
| **Customer card** | Address, City, Country, Emirate (UAE), TRN (UAE), Registration Number/Type, Payment Method. Missing fields are listed when the card is closed. |
| **VAT Posting Setup / VAT Clauses** | Tax Category (S, Z, E, O); exempt clauses need an **Exemption Reason Code** |
| **Reason Codes** | Credit Note Reason for credit notes |
| **Transaction Types** | E-Invoicing Code and Out of Scope (section 5) |
| **Billing Frequencies** | Codes for continuous supply (including OTHERS) |

## 7. Testing period and go-live

1. **While testing (STAGE / UAT):**
   - Set a **Test Start Date** before the Go-Live Date, so test documents are in scope.
   - In PROD the Test Start Date is not allowed.
2. **At go-live:**
   - Clear the Test Start Date.
   - Set **Environment = PROD**.
   - Enter the production API key and link the production source in Complyance.
   - Check the Go-Live Date.

## Main objects

| Object | Purpose |
|---|---|
| Codeunit 50100 *I2I E-Inv. JSON Builder* | Builds the Complyance GETS JSON |
| Codeunit 50203 *I2I E-Invoice Validator* | All e-invoicing checks |
| Codeunit 50210 *I2I E-Invoice Posting Validator* | Blocks posting (validated / unchanged / rules) |
| Codeunit 50102 *I2I E-Invoice Sender* | Sends open posted documents |
| Codeunit 50206 *I2I E-Invoice Report Job* | Checks status, ASP and FTA status |
| Codeunit 50209 *I2I E-Invoice API Client* | HTTP calls, error explanations, Test Connection |
| Codeunit 50212 *I2I E-Inv. Data Helper* | Shared lookups (Peppol ID, subdivision, flags, fingerprint) |
| Codeunit 50213 *I2I E-Invoice Header Mgt.* | E-Invoice records, status recording, reset |
| Codeunit 50204 *I2I E-Invoice Log Mgt.* | Log entries |
| Codeunit 50207 / 50208 | Job queue runner (`SEND`, `REPORT`) and job queue setup |
| Tables 50203 / 50205 / 50204 | E-Invoice Setup, E-Invoice Header, Log Entry |
| Pages 50225 / 50226 | Role center tiles and status chart (Business Manager) |
