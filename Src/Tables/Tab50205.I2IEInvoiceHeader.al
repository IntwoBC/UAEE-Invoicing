table 50205 "I2I E-Invoice Header"
{
    // One record per posted invoice / credit memo: what was (or would be) sent to Complyance
    // and what came back. Filled from the posted document only - never read back as input.
    Caption = 'E-Invoice Header';
    DataClassification = CustomerContent;
    DrillDownPageId = "I2I E-Invoice List";
    LookupPageId = "I2I E-Invoice List";
    // OnDelete removes this header's lines and errors; table triggers run with the table's own rights.
    Permissions = tabledata "I2I E-Invoice Line" = RD, tabledata "I2I E-Invoice Error" = RD;

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
            AutoIncrement = true;
            Editable = false;
        }
        field(2; "Document Type"; Enum "Sales Document Type")
        {
            Caption = 'Document Type';
        }
        field(3; "Document No."; Code[20])
        {
            Caption = 'Document No.';
        }
        field(4; "Status"; Enum "I2I E-Invoice Status")
        {
            Caption = 'ASP Status';
            ToolTip = 'Specifies the status of the e-invoice at the ASP (Complyance): Open, In Progress, Accepted, Failed, and so on.';
        }
        field(5; "Posting Date"; Date)
        {
            Caption = 'Posting Date';
        }
        field(10; "UUID"; Text[50])
        {
            Caption = 'UUID (BTAE-07)';
        }
        field(11; "Base Type"; Text[30])
        {
            Caption = 'Base Type (IBT-003)';
        }
        field(12; "Modifiers"; Text[100])
        {
            Caption = 'Modifiers (BTAE-02)';
        }
        field(13; "Issue Date"; Date)
        {
            Caption = 'Issue Date (IBT-002)';
        }
        field(14; "Due Date"; Date)
        {
            Caption = 'Due Date (IBT-009)';
        }
        field(15; "Currency Code"; Code[10])
        {
            Caption = 'Currency (IBT-005)';
        }
        field(16; "Tax Currency Code"; Code[10])
        {
            Caption = 'Tax Currency (IBT-006)';
        }
        field(17; "Exchange Rate"; Decimal)
        {
            Caption = 'Exchange Rate (BTAE-04)';
            DecimalPlaces = 0 : 6;
        }
        field(18; "Original Invoice No."; Code[20])
        {
            Caption = 'Original Invoice No. (IBT-025)';
        }
        field(19; "Original Invoice Date"; Date)
        {
            Caption = 'Original Invoice Date (IBT-026)';
        }
        field(20; "Credit Note Reason"; Text[50])
        {
            Caption = 'Credit Note Reason (BTAE-03)';
        }
        field(21; "Period Start Date"; Date)
        {
            Caption = 'Period Start (IBT-073)';
        }
        field(22; "Period End Date"; Date)
        {
            Caption = 'Period End (IBT-074)';
        }
        field(23; "Billing Frequency"; Text[30])
        {
            Caption = 'Billing Frequency (IBT-008)';
        }
        // Invoice note sent to Complyance. Holds the Billing Frequency Note when Billing Frequency is Others.
        field(27; "Invoice Note"; Text[1000])
        {
            Caption = 'Invoice Note (IBT-022)';
        }
        field(24; "Payment Means"; Text[50])
        {
            Caption = 'Payment Means (IBT-081)';
        }
        field(25; "Payee IBAN"; Text[50])
        {
            Caption = 'Payee IBAN (IBT-084)';
        }
        field(26; "Payment Terms"; Text[100])
        {
            Caption = 'Payment Terms (IBT-020)';
        }
        field(30; "Seller Name"; Text[100])
        {
            Caption = 'Seller Name (IBT-027)';
        }
        field(31; "Seller TRN"; Text[20])
        {
            Caption = 'Seller TRN (IBT-031)';
        }
        field(32; "Seller Peppol ID"; Text[50])
        {
            Caption = 'Seller Peppol ID (IBT-034)';
        }
        field(33; "Seller Peppol Scheme"; Text[10])
        {
            Caption = 'Seller Peppol Scheme';
        }
        field(34; "Seller Registration Type"; Code[20])
        {
            Caption = 'Seller Registration Type (BTAE-15)';
        }
        field(35; "Seller Registration No."; Text[50])
        {
            Caption = 'Seller Registration No. (IBT-030)';
        }
        field(36; "Seller Authority Name"; Text[100])
        {
            Caption = 'Seller Authority Name (BTAE-12)';
        }
        field(37; "Seller Address"; Text[250])
        {
            Caption = 'Seller Address (IBT-035)';
        }
        field(38; "Seller City"; Text[50])
        {
            Caption = 'Seller City (IBT-037)';
        }
        field(39; "Seller Emirate"; Text[50])
        {
            Caption = 'Seller Emirate (IBT-039)';
        }
        field(40; "Seller Country"; Code[10])
        {
            Caption = 'Seller Country (IBT-040)';
        }
        field(50; "Customer No."; Code[20])
        {
            Caption = 'Customer No.';
            TableRelation = Customer;
        }
        field(51; "Buyer Name"; Text[100])
        {
            Caption = 'Buyer Name (IBT-044)';
        }
        field(52; "Buyer TRN"; Text[20])
        {
            Caption = 'Buyer TRN (IBT-048)';
        }
        field(53; "Buyer Peppol ID"; Text[50])
        {
            Caption = 'Buyer Peppol ID (IBT-049)';
        }
        field(54; "Buyer Peppol Scheme"; Text[10])
        {
            Caption = 'Buyer Peppol Scheme';
        }
        field(55; "Buyer Registration Type"; Code[20])
        {
            Caption = 'Buyer Registration Type (BTAE-16)';
        }
        field(56; "Buyer Registration No."; Text[50])
        {
            Caption = 'Buyer Registration No. (IBT-047)';
        }
        field(57; "Buyer Authority Name"; Text[100])
        {
            Caption = 'Buyer Authority Name (BTAE-11)';
        }
        field(58; "Buyer Address"; Text[250])
        {
            Caption = 'Buyer Address (IBT-050)';
        }
        field(59; "Buyer City"; Text[50])
        {
            Caption = 'Buyer City (IBT-052)';
        }
        field(60; "Buyer Emirate"; Text[50])
        {
            Caption = 'Buyer Emirate / State (IBT-054)';
        }
        field(61; "Buyer Country"; Code[10])
        {
            Caption = 'Buyer Country (IBT-055)';
        }
        field(62; "Beneficiary ID"; Text[20])
        {
            Caption = 'Beneficiary ID (free zone)';
        }
        field(70; "Total Taxable Amount"; Decimal)
        {
            Caption = 'Total Taxable Amount (IBT-109)';
            AutoFormatType = 1;
        }
        field(71; "Total VAT Amount"; Decimal)
        {
            Caption = 'Total VAT Amount (IBT-110)';
            AutoFormatType = 1;
        }
        field(72; "Total Incl. VAT"; Decimal)
        {
            Caption = 'Total Incl. VAT (IBT-112)';
            AutoFormatType = 1;
        }
        field(73; "Amount Due"; Decimal)
        {
            Caption = 'Amount Due (IBT-115)';
            AutoFormatType = 1;
        }
        field(74; "Total Incl. VAT (AED)"; Decimal)
        {
            Caption = 'Total Incl. VAT in AED (BTAE-20)';
            AutoFormatType = 1;
        }
        field(75; "Total VAT (AED)"; Decimal)
        {
            Caption = 'Total VAT in AED (IBT-111)';
            AutoFormatType = 1;
        }
        field(80; "Environment"; Text[20])
        {
            Caption = 'Environment';
        }
        field(81; "Purpose"; Text[20])
        {
            Caption = 'Purpose';
        }
        field(82; "Source"; Text[80])
        {
            Caption = 'Source';
        }
        field(83; "Complyance Document ID"; Text[100])
        {
            Caption = 'Complyance Document ID';
        }
        field(84; "Final State"; Text[50])
        {
            Caption = 'Final State';
        }
        field(85; "Attempt Count"; Integer)
        {
            Caption = 'Attempt Count';
        }
        field(86; "Last HTTP Status"; Integer)
        {
            Caption = 'Last HTTP Status';
        }
        field(87; "Last Message"; Text[2048])
        {
            Caption = 'Last Message';
        }
        field(88; "Last Validated At"; DateTime)
        {
            Caption = 'Last Validated At';
        }
        field(89; "Last Validated By"; Code[50])
        {
            Caption = 'Last Validated By';
        }
        field(90; "First Sent At"; DateTime)
        {
            Caption = 'First Sent At';
        }
        field(91; "Last Sent At"; DateTime)
        {
            Caption = 'Last Sent At';
        }
        field(92; "Completed At"; DateTime)
        {
            Caption = 'Completed At';
        }
        field(93; "Request JSON"; Blob)
        {
            Caption = 'Request JSON';
        }
        field(94; "Response JSON"; Blob)
        {
            Caption = 'Response JSON';
        }
        field(95; "No. of Lines"; Integer)
        {
            Caption = 'No. of Lines';
            FieldClass = FlowField;
            CalcFormula = count("I2I E-Invoice Line" where("Entry No." = field("Entry No.")));
            Editable = false;
        }
        field(96; "No. of Errors"; Integer)
        {
            Caption = 'No. of Errors';
            FieldClass = FlowField;
            CalcFormula = count("I2I E-Invoice Error" where("Entry No." = field("Entry No."), Severity = const(Error)));
            Editable = false;
        }
        field(98; "No. of Warnings"; Integer)
        {
            Caption = 'No. of Warnings';
            FieldClass = FlowField;
            CalcFormula = count("I2I E-Invoice Error" where("Entry No." = field("Entry No."), Severity = const(Warning)));
            Editable = false;
        }
        field(97; "No. of Line Errors"; Integer)
        {
            Caption = 'Lines with Errors';
            FieldClass = FlowField;
            CalcFormula = count("I2I E-Invoice Line" where("Entry No." = field("Entry No."), Status = const(Error)));
            Editable = false;
        }
        field(100; "Complyance State"; Text[50])
        {
            Caption = 'Complyance State';
            ToolTip = 'Specifies the latest Complyance processing state (for example queued, final_valid, final_invalid, rejected).';
            Editable = false;
        }
        field(101; "Government Status"; Text[50])
        {
            Caption = 'Government Status';
            ToolTip = 'Specifies the status shown by Complyance for the tax authority (for example VALID, IN_PROGRESS, INVALID).';
            Editable = false;
        }
        field(102; "Government Internal Status"; Text[50])
        {
            Caption = 'Government Stage';
            ToolTip = 'Specifies the internal stage of the tax reporting flow (for example C5_SUBMITTED, ACCEPTED_BY_C5).';
            Editable = false;
        }
        field(103; "Peppol Status"; Text[30])
        {
            Caption = 'Peppol Status';
            ToolTip = 'Specifies the Peppol document status (for example SUBMITTED, ACCEPTED, REJECTED).';
            Editable = false;
        }
        field(104; "Government Response Code"; Text[10])
        {
            Caption = 'Government Response Code';
            ToolTip = 'Specifies the response code of the tax authority (AP = accepted, AB = accepted with remarks, RE = rejected).';
            Editable = false;
        }
        field(105; "Government Status At"; DateTime)
        {
            Caption = 'Government Status At';
            ToolTip = 'Specifies when the current government status was reached (UTC).';
            Editable = false;
        }
        field(106; "FTA Approval"; Text[30])
        {
            Caption = 'FTA Approval';
            ToolTip = 'Specifies the FTA approval status reported by Complyance (APPROVED when the e-invoice is approved).';
            Editable = false;
        }
        field(107; "Compliance UUID"; Text[50])
        {
            Caption = 'Compliance UUID';
            ToolTip = 'Specifies the UUID that Complyance assigned to the e-invoice sent to the tax authority.';
            Editable = false;
        }
        field(108; "Validation Result"; Text[30])
        {
            Caption = 'Validation Result';
            ToolTip = 'Specifies the overall result of the Complyance validation steps.';
            Editable = false;
        }
        field(109; "Failure Reason"; Text[2048])
        {
            Caption = 'Failure Reason';
            ToolTip = 'Specifies why the e-invoice failed: Complyance errors, failed validation steps or the tax authority response. Empty when nothing is wrong.';
            Editable = false;
        }
        field(110; "Last Status Check At"; DateTime)
        {
            Caption = 'Last Status Check At';
            ToolTip = 'Specifies when the status was last checked with Complyance.';
            Editable = false;
        }
        field(112; "FTA Status"; Enum "I2I FTA Status")
        {
            Caption = 'FTA Status';
            ToolTip = 'Specifies the result of the tax authority (FTA): Submitted, Acknowledged, Accepted or Rejected.';
            Editable = false;
        }
    }
    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
        key(Document; "Document Type", "Document No.")
        {
            Unique = true;
        }
        key(StatusKey; Status, "Posting Date")
        {
        }
    }

    trigger OnDelete()
    var
        EInvoiceLine: Record "I2I E-Invoice Line";
        EInvoiceError: Record "I2I E-Invoice Error";
    begin
        EInvoiceLine.SetRange("Entry No.", "Entry No.");
        EInvoiceLine.DeleteAll();
        EInvoiceError.SetRange("Entry No.", "Entry No.");
        EInvoiceError.DeleteAll();
    end;

    procedure SetBlobText(BlobFieldNo: Integer; Value: Text)
    var
        OutStr: OutStream;
    begin
        case BlobFieldNo of
            FieldNo("Request JSON"):
                begin
                    Clear("Request JSON");
                    if Value <> '' then begin
                        "Request JSON".CreateOutStream(OutStr, TextEncoding::UTF8);
                        OutStr.WriteText(Value);
                    end;
                end;
            FieldNo("Response JSON"):
                begin
                    Clear("Response JSON");
                    if Value <> '' then begin
                        "Response JSON".CreateOutStream(OutStr, TextEncoding::UTF8);
                        OutStr.WriteText(Value);
                    end;
                end;
        end;
    end;

    procedure GetBlobText(BlobFieldNo: Integer): Text
    var
        InStr: InStream;
        Value: Text;
        Chunk: Text;
    begin
        case BlobFieldNo of
            FieldNo("Request JSON"):
                begin
                    CalcFields("Request JSON");
                    if not "Request JSON".HasValue() then
                        exit('');
                    "Request JSON".CreateInStream(InStr, TextEncoding::UTF8);
                end;
            FieldNo("Response JSON"):
                begin
                    CalcFields("Response JSON");
                    if not "Response JSON".HasValue() then
                        exit('');
                    "Response JSON".CreateInStream(InStr, TextEncoding::UTF8);
                end;
            else
                exit('');
        end;
        while not InStr.EOS() do begin
            InStr.ReadText(Chunk);
            Value += Chunk;
        end;
        exit(Value);
    end;
}
