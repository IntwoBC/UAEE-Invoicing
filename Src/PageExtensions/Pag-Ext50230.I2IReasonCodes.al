pageextension 50230 "I2I Reason Codes" extends "Reason Codes"
{
    layout
    {
        addafter(Description)
        {
            field("I2I Credit Note Reason"; Rec."I2I Credit Note Reason")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies the PINT AE credit note reason sent to Complyance when this reason code is used on a sales credit memo.';
            }
        }
    }
}
