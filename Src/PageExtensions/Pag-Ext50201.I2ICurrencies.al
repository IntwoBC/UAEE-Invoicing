pageextension 50201 "I2I Currencies" extends Currencies
{
    layout
    {
        addafter(CurrencyFactor)
        {
            field("I2I Fixed Rate"; Rec."I2I Fixed Rate")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies the value of the Fixed Rate field.', Comment = '%';
            }
        }
    }
}
