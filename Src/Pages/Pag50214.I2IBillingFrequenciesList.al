page 50214 "I2I Billing Frequencies"
{
    Caption = 'Billing Frequencies';
    PageType = List;
    SourceTable = "I2I Billing Frequencies";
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
                    Caption = 'Name';
                }
            }
        }
    }
}
