pageextension 50220 "I2I Ship-to Address" extends "Ship-to Address"
{
    layout
    {
        modify(County)
        {
            Visible = false;
        }
        addafter("Country/Region Code")
        {
            field("I2I County"; Rec."I2I County")
            {
                ApplicationArea = All;
                CaptionClass = '3,' + CountyCaption;
                ToolTip = 'Specifies the county, state, or emirate of the ship-to address.';
            }
        }
    }
    var
        CountyCaptionMgt: Codeunit "I2I County Caption Service";
        CountyCaption: Text;

    trigger OnAfterGetRecord()
    begin
        CountyCaption := CountyCaptionMgt.GetCountyCaption(Rec."Country/Region Code");
    end;
}
