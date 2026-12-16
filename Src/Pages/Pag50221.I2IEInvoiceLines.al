page 50221 "I2I E-Invoice Lines"
{
    ApplicationArea = All;
    Caption = 'E-Invoice Lines';
    PageType = ListPart;
    SourceTable = "I2I E-Invoice Line";
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Line ID"; Rec."Line ID")
                {
                    ToolTip = 'Specifies the line id.';
                }
                field("Type"; Rec."Type")
                {
                    ToolTip = 'Specifies the type.';
                }
                field("No."; Rec."No.")
                {
                    ToolTip = 'Specifies the no.';
                }
                field("Name"; Rec."Name")
                {
                    ToolTip = 'Specifies the name.';
                }
                field("Description"; Rec."Description")
                {
                    ToolTip = 'Specifies the description.';
                }
                field("Quantity"; Rec."Quantity")
                {
                    ToolTip = 'Specifies the quantity.';
                }
                field("Unit Code"; Rec."Unit Code")
                {
                    ToolTip = 'Specifies the unit code.';
                }
                field("Net Price"; Rec."Net Price")
                {
                    ToolTip = 'Specifies the net price.';
                }
                field("Gross Price"; Rec."Gross Price")
                {
                    ToolTip = 'Specifies the gross price.';
                }
                field("Base Quantity"; Rec."Base Quantity")
                {
                    ToolTip = 'Specifies the base quantity.';
                }
                field("Taxable Amount"; Rec."Taxable Amount")
                {
                    ToolTip = 'Specifies the taxable amount.';
                }
                field("Tax Category"; Rec."Tax Category")
                {
                    ToolTip = 'Specifies the tax category.';
                }
                field("Tax Rate"; Rec."Tax Rate")
                {
                    ToolTip = 'Specifies the tax rate.';
                }
                field("VAT Amount"; Rec."VAT Amount")
                {
                    ToolTip = 'Specifies the vat amount.';
                }
                field("Line Total"; Rec."Line Total")
                {
                    ToolTip = 'Specifies the line total.';
                }
                field("Exemption Reason"; Rec."Exemption Reason")
                {
                    ToolTip = 'Specifies the exemption reason.';
                }
                field("Exemption Reason Code"; Rec."Exemption Reason Code")
                {
                    ToolTip = 'Specifies the exemption reason code.';
                }
                field("Item Type"; Rec."Item Type")
                {
                    ToolTip = 'Specifies the item type.';
                }
                field("SAC Code"; Rec."SAC Code")
                {
                    ToolTip = 'Specifies the sac code.';
                }
                field("HS Code"; Rec."HS Code")
                {
                    ToolTip = 'Specifies the hs code.';
                }
                field("Line Amount (AED)"; Rec."Line Amount (AED)")
                {
                    ToolTip = 'Specifies the line amount (aed).';
                }
                field("VAT Amount (AED)"; Rec."VAT Amount (AED)")
                {
                    ToolTip = 'Specifies the vat amount (aed).';
                }
                field("Status"; Rec."Status")
                {
                    StyleExpr = LineStyle;
                    ToolTip = 'Specifies the status.';
                }
                field("No. of Errors"; Rec."No. of Errors")
                {
                    ToolTip = 'Specifies the no. of errors.';
                }
                field("Error Message"; Rec."Error Message")
                {
                    StyleExpr = LineStyle;
                    ToolTip = 'Specifies the error message.';
                }
                field("Source Line No."; Rec."Source Line No.")
                {
                    ToolTip = 'Specifies the source line no.';
                }
            }
        }
    }

    var
        LineStyle: Text;

    trigger OnAfterGetRecord()
    begin
        case Rec.Status of
            Rec.Status::Error:
                LineStyle := 'Unfavorable';
            Rec.Status::Warning:
                LineStyle := 'Ambiguous';
            else
                LineStyle := 'Standard';
        end;
    end;
}
