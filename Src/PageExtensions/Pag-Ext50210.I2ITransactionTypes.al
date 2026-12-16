pageextension 50210 "I2I Transaction Types" extends "Transaction Types"
{
    layout
    {
        addafter(Description)
        {
            field("I2I E-Invoicing Code"; Rec."I2I E-Invoicing Code")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies the 8-digit UAE transaction type flags sent to Complyance as modifiers. Positions: 1 Free Trade Zone, 2 Deemed Supply, 3 Margin Scheme, 4 Summary, 5 Continuous Supply, 6 Disclosed Agent, 7 E-Commerce, 8 Export. Example: 00001001 = export with continuous supply.';
            }
            field("I2I Out of Scope"; Rec."I2I Out of Scope")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies that documents with this transaction type are out of scope of UAE VAT (every line has Tax Category E or O).';
            }
        }
    }
}
