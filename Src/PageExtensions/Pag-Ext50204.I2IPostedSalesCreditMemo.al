pageextension 50204 "I2I Posted Sales Credit Memo" extends "Posted Sales Credit Memo"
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
                field("I2I Transaction Type"; Rec."Transaction Type")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the transaction type that decides the e-invoice modifiers (export, free trade zone, continuous supply, out of scope, and so on).';
                }
                field("I2I Remittance Reference"; Rec."I2I Remittance Reference")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the Remittance Reference field.', Comment = '%';
                }
                field("I2I Invoice Period Start Date"; Rec."I2I Invoice Period Start Date")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the Invoicing Period Start Date field.', Comment = '%';
                }
                field("I2I Invoice Period End Date"; Rec."I2I Invoice Period End Date")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the Invoicing Period End Date field.', Comment = '%';
                }
                field("I2I Customs Reference"; Rec."I2I Customs Reference")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the Customs Reference field.', Comment = '%';
                }
                field("I2I Billing Frequency"; Rec."I2I Billing Frequency")
                {
                    ApplicationArea = All;
                }
                field("I2I Billing Frequency Note"; Rec."I2I Billing Frequency Note")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies how often the supply is billed when Billing Frequency is Others. It is sent to Complyance as the invoice note.';
                }
                field("E-Invoice Status"; Rec."I2I E-Invoice Status")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the status of the e-invoice at the ASP (Complyance).';
                }
                field("I2I FTA Status"; Rec."I2I FTA Status")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the result of the tax authority (FTA): Submitted, Acknowledged, Accepted or Rejected.';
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
