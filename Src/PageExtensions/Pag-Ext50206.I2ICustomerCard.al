pageextension 50206 "I2I Customer Card" extends "Customer Card"
{
    layout
    {
        modify(Address)
        {
            ShowMandatory = EInvoicingEnabled;
        }
        modify(City)
        {
            ShowMandatory = EInvoicingEnabled;
        }
        modify("Country/Region Code")
        {
            ShowMandatory = EInvoicingEnabled;
        }
        modify("VAT Registration No.")
        {
            ShowMandatory = EInvoicingEnabled and CustomerIsUAE;
        }
        modify("Registration Number")
        {
            ShowMandatory = EInvoicingEnabled;
        }
        modify("Payment Method Code")
        {
            ShowMandatory = EInvoicingEnabled;
        }
        modify(County)
        {
            Visible = false;
        }
        addafter("Country/Region Code")
        {
            field("I2I County"; Rec."I2I County")
            {
                ApplicationArea = All;
                CaptionClass = '3,' + CountyCaption;
                ShowMandatory = EInvoicingEnabled and CustomerIsUAE;
                ToolTip = 'Specifies the county, state, or emirate of the customer.';
            }
        }
        addlast(content)
        {
            group("E-Invoicing")
            {
                field("I2I Peppol ID available"; Rec."I2I Peppol ID available")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies whether the customer has its own Peppol ID. If not, e-invoices use the Exports Peppol ID from Company Information for an export, and the Domestic Peppol ID for every other document (also a foreign customer that is not an export).';
                }
                field("Peppol ID"; Rec."I2I Peppol ID")
                {
                    ApplicationArea = All;
                    Editable = Rec."I2I Peppol ID available";
                    ShowMandatory = EInvoicingEnabled and Rec."I2I Peppol ID available";
                    ToolTip = 'Specifies the customer''s own Peppol ID as 0235:<10-digit TIN>. Used only when Peppol ID available is ticked.';
                }
                field("Registration Type"; Rec."I2I Registration Type")
                {
                    ApplicationArea = All;
                    ShowMandatory = EInvoicingEnabled and Rec."I2I Peppol ID available";
                    ToolTip = 'Specifies the value of the Registration Type field.', Comment = '%';
                }
                field("Trade Lic. Iss. Authority"; Rec."I2I Trade Lic. Iss. Authority")
                {
                    ApplicationArea = All;
                    ShowMandatory = EInvoicingEnabled and (Rec."I2I Registration Type" = 'TL');
                    ToolTip = 'Specifies the value of the Trade Licence Issuing Authority field.', Comment = '%';
                }
                field("I2I Free Zone Entity"; Rec."I2I Free Zone Entity")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the Free Zone Entity field.', Comment = '%';
                }
            }
        }
    }
    var
        CountyCaptionMgt: Codeunit "I2I County Caption Service";
        EInvoiceHelper: Codeunit "I2I E-Inv. Data Helper";
        CountyCaption: Text;
        EInvoicingEnabled: Boolean;
        CustomerIsUAE: Boolean;
        MissingInfoQst: Label 'Customer %1 is missing information that may be needed for e-invoicing:\%2\\Close the customer card anyway?', Comment = '%1 = customer no., %2 = list of fields, one per line';

    trigger OnOpenPage()
    begin
        EInvoicingEnabled := EInvoiceHelper.IsEnabled();
    end;

    trigger OnAfterGetRecord()
    begin
        CountyCaption := CountyCaptionMgt.GetCountyCaption(Rec."Country/Region Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        CustomerIsUAE := (Rec."Country/Region Code" = '') or (EInvoiceHelper.GetCountryISO(Rec."Country/Region Code") = 'AE');
    end;

    // Warns (does not block) when e-invoicing fields are empty. No = stay on the card and fill them.
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        MissingFields: Text;
    begin
        if not EInvoicingEnabled then
            exit(true);
        if Rec."No." = '' then
            exit(true);
        if not GuiAllowed() then
            exit(true);
        MissingFields := GetMissingEInvoicingFields();
        if MissingFields = '' then
            exit(true);
        // The text is put together first and then shown, so the backslashes between the fields also become new lines
        // (a backslash only starts a new line in the text Confirm receives, not in the values put into it).
        exit(Confirm(StrSubstNo(MissingInfoQst, Rec."No.", MissingFields), true));
    end;

    local procedure GetMissingEInvoicingFields() MissingFields: Text
    begin
        AddIfMissing(MissingFields, Rec.Address + Rec."Address 2", Rec.FieldCaption(Address));
        AddIfMissing(MissingFields, Rec.City, Rec.FieldCaption(City));
        AddIfMissing(MissingFields, Rec."Country/Region Code", Rec.FieldCaption("Country/Region Code"));
        if CustomerIsUAE then begin
            AddIfMissing(MissingFields, Rec."I2I County", 'Emirate (County)');
            AddIfMissing(MissingFields, Rec."VAT Registration No.", Rec.FieldCaption("VAT Registration No."));
        end;
        AddIfMissing(MissingFields, Rec."Registration Number", Rec.FieldCaption("Registration Number"));
        AddIfMissing(MissingFields, Rec."Payment Method Code", Rec.FieldCaption("Payment Method Code"));
        AddIfMissing(MissingFields, Rec."Payment Terms Code", Rec.FieldCaption("Payment Terms Code"));
        if Rec."I2I Peppol ID available" then begin
            AddIfMissing(MissingFields, Rec."I2I Peppol ID", Rec.FieldCaption("I2I Peppol ID"));
            AddIfMissing(MissingFields, Rec."I2I Registration Type", Rec.FieldCaption("I2I Registration Type"));
        end;
        if Rec."I2I Registration Type" = 'TL' then
            AddIfMissing(MissingFields, Rec."I2I Trade Lic. Iss. Authority", Rec.FieldCaption("I2I Trade Lic. Iss. Authority"));
    end;

    local procedure AddIfMissing(var MissingFields: Text; Value: Text; FieldName: Text)
    begin
        if DelChr(Value, '<>', ' ') <> '' then
            exit;
        if MissingFields <> '' then
            MissingFields += '\';
        MissingFields += '•  ' + FieldName;
    end;
}
