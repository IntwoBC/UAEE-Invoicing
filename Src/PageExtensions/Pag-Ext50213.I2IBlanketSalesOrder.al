pageextension 50213 "I2I Blanket Sales Order" extends "Blanket Sales Order"
{
    layout
    {
        modify("Sell-to County")
        {
            Visible = false;
        }
        modify("Bill-to County")
        {
            Visible = false;
        }
        modify("Ship-to County")
        {
            Visible = false;
        }
        addafter("Sell-to Country/Region Code")
        {
            field("I2I Sell-to County"; Rec."I2I Sell-to County")
            {
                ApplicationArea = All;
                CaptionClass = '3,' + SellToCountyCaption;
                ToolTip = 'Specifies the county, state, or emirate of the sell-to address.';
            }
        }
        addafter("Bill-to Country/Region Code")
        {
            field("I2I Bill-to County"; Rec."I2I Bill-to County")
            {
                ApplicationArea = All;
                CaptionClass = '3,' + BillToCountyCaption;
                ToolTip = 'Specifies the county, state, or emirate of the bill-to address.';
            }
        }
        addafter("Ship-to Country/Region Code")
        {
            field("I2I Ship-to County"; Rec."I2I Ship-to County")
            {
                ApplicationArea = All;
                CaptionClass = '3,' + ShipToCountyCaption;
                ToolTip = 'Specifies the county, state, or emirate of the ship-to address.';
            }
        }
        addafter("Invoice Details")
        {
            group("E-Invoicing")
            {
                field("I2I Remittance Reference"; Rec."I2I Remittance Reference")
                {
                    ApplicationArea = All;
                }
                field("I2I Invoice Period Start Date"; Rec."I2I Invoice Period Start Date")
                {
                    ApplicationArea = All;
                }
                field("I2I Invoice Period End Date"; Rec."I2I Invoice Period End Date")
                {
                    ApplicationArea = All;
                }
                field("I2I Customs Reference"; Rec."I2I Customs Reference")
                {
                    ApplicationArea = All;
                }
                field("I2I Billing Frequency"; Rec."I2I Billing Frequency")
                {
                    ApplicationArea = All;
                }
            }
        }
    }
    var
        CountyCaptionMgt: Codeunit "I2I County Caption Service";
        SellToCountyCaption: Text;
        BillToCountyCaption: Text;
        ShipToCountyCaption: Text;

    trigger OnAfterGetRecord()
    begin
        SellToCountyCaption := CountyCaptionMgt.GetCountyCaption(Rec."Sell-to Country/Region Code");
        BillToCountyCaption := CountyCaptionMgt.GetCountyCaption(Rec."Bill-to Country/Region Code");
        ShipToCountyCaption := CountyCaptionMgt.GetCountyCaption(Rec."Ship-to Country/Region Code");
    end;
}
