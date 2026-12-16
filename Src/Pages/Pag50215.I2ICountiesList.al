page 50215 "I2I Counties"
{
    Caption = 'Counties';
    PageType = List;
    SourceTable = "I2I Counties";
    ApplicationArea = All;
    UsageCategory = Lists;


    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("I2I Country Region Code"; Rec."I2I Country Region Code")
                {
                    Editable = false;
                    ApplicationArea = All;
                }
                field("I2I County Code"; Rec."I2I County Code")
                {
                    ApplicationArea = All;
                }
                field("I2I County Name"; Rec."I2I County Name")
                {
                    ApplicationArea = All;
                }
            }
        }
    }
}
