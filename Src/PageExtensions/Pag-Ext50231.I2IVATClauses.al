pageextension 50231 "I2I VAT Clauses" extends "VAT Clauses"
{
    layout
    {
        addafter("Description 2")
        {
            field("I2I Exemption Reason Code"; Rec."I2I Exemption Reason Code")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies the PINT AE exemption reason code sent to Complyance for exempt (E) lines that use this VAT clause.';
            }
        }
    }
}
