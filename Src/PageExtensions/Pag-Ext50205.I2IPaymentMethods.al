pageextension 50205 "I2I Payment Methods" extends "Payment Methods"
{
    layout
    {
        addafter(Description)
        {
            field("I2I Payment Means Code"; Rec."I2I Payment Means Caption")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies the value of the Payment Means Code field.', Comment = '%';
            }
        }
    }
}
