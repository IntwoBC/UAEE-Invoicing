pageextension 50227 "I2I Posted Purch. Cr. Memo" extends "Posted Purchase Credit Memo"
{
    layout
    {
        modify("Buy-from County")
        {
            Visible = false;
        }
        modify("Pay-to County")
        {
            Visible = false;
        }
        addafter("Buy-from Country/Region Code")
        {
            field("I2I Buy-from County"; Rec."I2I Buy-from County")
            {
                ApplicationArea = All;
                CaptionClass = '3,' + BuyFromCountyCaption;
                ToolTip = 'Specifies the county, state, or emirate of the buy-from address.';
            }
        }
        addafter("Pay-to Country/Region Code")
        {
            field("I2I Pay-to County"; Rec."I2I Pay-to County")
            {
                ApplicationArea = All;
                CaptionClass = '3,' + PayToCountyCaption;
                ToolTip = 'Specifies the county, state, or emirate of the pay-to address.';
            }
        }
    }
    var
        CountyCaptionMgt: Codeunit "I2I County Caption Service";
        BuyFromCountyCaption: Text;
        PayToCountyCaption: Text;

    trigger OnAfterGetRecord()
    begin
        BuyFromCountyCaption := CountyCaptionMgt.GetCountyCaption(Rec."Buy-from Country/Region Code");
        PayToCountyCaption := CountyCaptionMgt.GetCountyCaption(Rec."Pay-to Country/Region Code");
    end;
}
