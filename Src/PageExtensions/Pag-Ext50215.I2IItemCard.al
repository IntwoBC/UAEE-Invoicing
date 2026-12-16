pageextension 50215 "I2I Item Card" extends "Item Card"
{
    layout
    {
        addlast(content)
        {
            group("E-Invoicing")
            {
                field("I2I SAC Code"; Rec."I2I SAC Code")
                {
                    ApplicationArea = All;
                    Editable = Rec.Type = Rec.Type::Service;
                    ToolTip = 'Specifies the SAC Code for service items.';
                }
            }
        }
    }
}
