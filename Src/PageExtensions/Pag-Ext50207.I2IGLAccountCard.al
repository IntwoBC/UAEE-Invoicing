pageextension 50207 "I2I G/L Account Card" extends "G/L Account Card"
{
    layout
    {
        addlast(content)
        {
            group("E-Invoicing")
            {
                field("SAC Code"; Rec."I2I SAC Code")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the SAC Code field.', Comment = '%';
                }
            }
        }
    }
}
