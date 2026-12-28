tableextension 50203 "I2I Sales Header" extends "Sales Header"
{
    fields
    {
        field(50200; "I2I Remittance Reference"; Text[100])
        {
            Caption = 'Remittance Reference';
            DataClassification = ToBeClassified;
        }
        field(50201; "I2I Invoice Period Start Date"; Date)
        {
            Caption = 'Invoicing Period Start Date';
            DataClassification = ToBeClassified;

            trigger OnValidate()
            begin
                CheckInvoicePeriod();
            end;
        }
        field(50202; "I2I Invoice Period End Date"; Date)
        {
            Caption = 'Invoicing Period End Date';
            DataClassification = ToBeClassified;

            trigger OnValidate()
            begin
                CheckInvoicePeriod();
            end;
        }
        // Set by the Validate E-Invoice action when the document passes. Posting is only allowed while it is set
        // and the document has not changed since (the fingerprint below is compared at posting).
        field(50220; "I2I E-Invoice Validated"; Boolean)
        {
            Caption = 'E-Invoice Validated';
            ToolTip = 'Specifies whether the document passed Validate E-Invoice. It must be validated again after any change before it can be posted.';
            DataClassification = SystemMetadata;
            Editable = false;
        }
        field(50221; "I2I E-Inv. Validation Hash"; Text[64])
        {
            Caption = 'E-Invoice Validation Fingerprint';
            DataClassification = SystemMetadata;
            Editable = false;
        }
        field(50203; "I2I Customs Reference"; Text[50])
        {
            Caption = 'Customs Reference';
            DataClassification = ToBeClassified;
        }
        field(50204; "I2I Billing Frequency"; Code[10])
        {
            Caption = 'Billing Frequency';
            DataClassification = ToBeClassified;
            TableRelation = "I2I Billing Frequencies"."I2I Code";

            // Continuous supply follows the Billing Frequency, so the chosen Transaction Type is checked again
            // and cleared when it no longer fits.
            trigger OnValidate()
            var
                EInvoiceValidator: Codeunit "I2I E-Invoice Validator";
                WrongChoiceText: Text;
            begin
                if CurrFieldNo <> Rec.FieldNo("I2I Billing Frequency") then
                    exit;
                WrongChoiceText := EInvoiceValidator.CheckTransactionTypeChoice(Rec);
                if WrongChoiceText = '' then
                    exit;
                // A wrong Transaction Type is cleared (header and lines), so the user must pick the right one.
                Rec.Validate("Transaction Type", '');
                Message(WrongChoiceText);
            end;
        }
        // Explains the billing frequency when it is Others (continuous supply). Copied to the posted documents.
        field(50222; "I2I Billing Frequency Note"; Text[250])
        {
            Caption = 'Billing Frequency Note';
            ToolTip = 'Specifies how often the supply is billed when Billing Frequency is Others. Required for a continuous supply with Billing Frequency Others.';
            DataClassification = CustomerContent;
        }
        field(50206; "I2I Sell-to County"; Code[20])
        {
            Caption = 'Sell-to County';
            TableRelation = "I2I Counties"."I2I County Code" where("I2I Country Region Code" = field("Sell-to Country/Region Code"));

            // Keep the standard field in step, so BC copies it to new documents and reports show it.
            trigger OnValidate()
            begin
                Rec."Sell-to County" := Rec."I2I Sell-to County";
            end;
        }
        field(50207; "I2I Bill-to County"; Code[20])
        {
            Caption = 'Bill-to County';
            TableRelation = "I2I Counties"."I2I County Code" where("I2I Country Region Code" = field("Bill-to Country/Region Code"));

            // Keep the standard field in step, so BC copies it to new documents and reports show it.
            trigger OnValidate()
            begin
                Rec."Bill-to County" := Rec."I2I Bill-to County";
            end;
        }
        field(50208; "I2I Ship-to County"; Code[20])
        {
            Caption = 'Ship-to County';
            TableRelation = "I2I Counties"."I2I County Code" where("I2I Country Region Code" = field("Ship-to Country/Region Code"));

            // Keep the standard field in step, so BC copies it to new documents and reports show it.
            trigger OnValidate()
            begin
                Rec."Ship-to County" := Rec."I2I Ship-to County";
            end;
        }
        // A credit memo takes the Transaction Type of the invoice it corrects, unless the user already chose one.
        modify("Applies-to Doc. No.")
        {
            trigger OnAfterValidate()
            var
                SalesInvoiceHeader: Record "Sales Invoice Header";
                EInvHelper: Codeunit "I2I E-Inv. Data Helper";
            begin
                if not EInvHelper.IsEnabled() then
                    exit;
                if Rec."Transaction Type" <> '' then
                    exit;
                if Rec."Applies-to Doc. Type" <> Rec."Applies-to Doc. Type"::Invoice then
                    exit;
                if not SalesInvoiceHeader.Get(Rec."Applies-to Doc. No.") then
                    exit;
                if SalesInvoiceHeader."Transaction Type" <> '' then
                    Rec.Validate("Transaction Type", SalesInvoiceHeader."Transaction Type");
            end;
        }
        // Checks the user's choice straight away; a wrong one is cleared. Only when the user types or picks
        // the value (CurrFieldNo); copy document, Correct and the Applies-to copy above are not stopped here.
        modify("Transaction Type")
        {
            trigger OnAfterValidate()
            var
                EInvoiceValidator: Codeunit "I2I E-Invoice Validator";
                WrongChoiceText: Text;
            begin
                if CurrFieldNo <> Rec.FieldNo("Transaction Type") then
                    exit;
                WrongChoiceText := EInvoiceValidator.CheckTransactionTypeChoice(Rec);
                if WrongChoiceText = '' then
                    exit;
                // A wrong Transaction Type is cleared (header and lines), so the user must pick the right one.
                Rec.Validate("Transaction Type", '');
                Message(WrongChoiceText);
            end;
        }
    }

    // Records the result of Validate E-Invoice. When it passed, a fingerprint of the header and lines is kept,
    // so posting can tell whether the document was changed after it was validated.
    procedure SetEInvoiceValidated(Passed: Boolean)
    var
        EInvHelper: Codeunit "I2I E-Inv. Data Helper";
    begin
        Rec."I2I E-Invoice Validated" := Passed;
        if Passed then
            Rec."I2I E-Inv. Validation Hash" := CopyStr(EInvHelper.GetDocumentFingerprint(Rec), 1, MaxStrLen(Rec."I2I E-Inv. Validation Hash"))
        else
            Rec."I2I E-Inv. Validation Hash" := '';
        Rec.Modify(false);
    end;

    // The invoicing period cannot end before it starts (checked only when both dates are filled).
    local procedure CheckInvoicePeriod()
    var
        EInvHelper: Codeunit "I2I E-Inv. Data Helper";
    begin
        if not EInvHelper.IsEnabled() then
            exit;
        if (Rec."I2I Invoice Period Start Date" = 0D) or (Rec."I2I Invoice Period End Date" = 0D) then
            exit;
        if Rec."I2I Invoice Period End Date" < Rec."I2I Invoice Period Start Date" then
            Error(InvoicePeriodErr, Rec."I2I Invoice Period End Date", Rec."I2I Invoice Period Start Date");
    end;

    var
        InvoicePeriodErr: Label 'The Invoicing Period End Date (%1) cannot be before the Invoicing Period Start Date (%2).', Comment = '%1 = end date, %2 = start date';
}
