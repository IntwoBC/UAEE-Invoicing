page 50213 "I2I E-Inv Registration Types"
{
    Caption = 'E-Inv Registration Types';
    PageType = List;
    SourceTable = "I2I E-Inv Registration Type";
    ApplicationArea = All;
    UsageCategory = Lists;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("I2I Code"; Rec."I2I Code")
                {
                    ApplicationArea = All;
                }
                field("I2I Description"; Rec."I2I Description")
                {
                    ApplicationArea = All;
                }
            }
        }
    }
}
