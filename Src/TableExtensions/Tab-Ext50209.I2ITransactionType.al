tableextension 50209 "I2I Transaction Type" extends "Transaction Type"
{
    fields
    {
        // The 8-digit UAE transaction type flags (BTAE-02), for example 00000001 = export, 00001001 = export + continuous supply.
        field(50200; "I2I E-Invoicing Code"; Code[30])
        {
            Caption = 'E-Invoicing Code';
            DataClassification = CustomerContent;

            trigger OnValidate()
            var
                EInvHelper: Codeunit "I2I E-Inv. Data Helper";
            begin
                if Rec."I2I E-Invoicing Code" <> '' then
                    if not EInvHelper.IsValidTransactionFlags(Rec."I2I E-Invoicing Code") then
                        Error(InvalidFlagsErr);
                TestOutOfScopeCombination();
            end;
        }
        // Out of scope is not one of the 8 flags; Complyance gets it as the out_of_scope modifier.
        field(50201; "I2I Out of Scope"; Boolean)
        {
            Caption = 'Out of Scope';
            DataClassification = CustomerContent;

            trigger OnValidate()
            begin
                TestOutOfScopeCombination();
            end;
        }
    }

    // IBR-157-AE: an out-of-scope document cannot be a deemed supply, margin scheme or summary invoice.
    local procedure TestOutOfScopeCombination()
    begin
        if not Rec."I2I Out of Scope" then
            exit;
        if StrLen(Rec."I2I E-Invoicing Code") <> 8 then
            exit;
        if (CopyStr(Rec."I2I E-Invoicing Code", 2, 1) = '1') or (CopyStr(Rec."I2I E-Invoicing Code", 3, 1) = '1') or (CopyStr(Rec."I2I E-Invoicing Code", 4, 1) = '1') then
            Error(OutOfScopeCombinationErr);
        // An export must be a Tax Invoice (380), never Out of Scope (480).
        if CopyStr(Rec."I2I E-Invoicing Code", 8, 1) = '1' then
            Error(OutOfScopeExportErr);
    end;

    var
        InvalidFlagsErr: Label 'The E-Invoicing Code must be 8 digits of 0 or 1, for example 00000001 for export or 00001001 for export with continuous supply.';
        OutOfScopeExportErr: Label 'An out-of-scope transaction type cannot also be an export (position 8 must be 0). Export invoices must be Tax Invoices (380).';
        OutOfScopeCombinationErr: Label 'An out-of-scope transaction type cannot also be a deemed supply, margin scheme or summary invoice (positions 2, 3 and 4 must be 0).';
}
