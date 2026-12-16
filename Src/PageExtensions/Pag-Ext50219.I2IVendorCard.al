pageextension 50219 "I2I Vendor Card" extends "Vendor Card"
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
                ToolTip = 'Specifies the county, state, or emirate of the vendor.';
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
