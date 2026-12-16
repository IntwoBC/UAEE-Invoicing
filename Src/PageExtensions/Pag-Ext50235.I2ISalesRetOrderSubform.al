pageextension 50235 "I2I Sales Ret. Order Subform" extends "Sales Return Order Subform"
{
    // E-invoicing: every line needs a description (IBT-153) and a unit of measure with an
    // International Standard Code (IBT-130). Shown only while e-invoicing is enabled.
    layout
    {
        modify(Description)
        {
            ShowMandatory = EInvoicingEnabled and (Rec.Type <> Rec.Type::" ");
        }
        modify("Unit of Measure Code")
        {
            // G/L Account lines take the Default Unit Code from E-Invoice Setup; other lines need a unit
            // unless that default is set.
            ShowMandatory = EInvoicingEnabled and (not HasDefaultUnitCode) and (Rec.Type <> Rec.Type::" ") and (Rec.Type <> Rec.Type::"G/L Account");
        }
    }

    var
        EInvoiceHelper: Codeunit "I2I E-Inv. Data Helper";
        EInvoicingEnabled: Boolean;
        HasDefaultUnitCode: Boolean;

    trigger OnOpenPage()
    begin
        EInvoicingEnabled := EInvoiceHelper.IsEnabled();
        HasDefaultUnitCode := EInvoiceHelper.GetDefaultUnitCode() <> '';
    end;
}
