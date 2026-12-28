pageextension 50240 "I2I Posted Sales Cr. Memos" extends "Posted Sales Credit Memos"
{
    // ASP Status and FTA Status on the list, so users can see at a glance which documents still need attention.
    layout
    {
        addafter("Remaining Amount")
        {
            field("I2I E-Invoice Status"; Rec."I2I E-Invoice Status")
            {
                ApplicationArea = All;
                Caption = 'ASP Status';
                ToolTip = 'Specifies the status of the e-invoice at the ASP (Complyance): Open, In Progress, Accepted, Failed, Technical Error, Validation Error or Rejected.';
                StyleExpr = ASPStatusStyle;
            }
            field("I2I FTA Status"; Rec."I2I FTA Status")
            {
                ApplicationArea = All;
                Caption = 'FTA Status';
                ToolTip = 'Specifies the result of the tax authority (FTA): Submitted, Acknowledged, Accepted or Rejected.';
                StyleExpr = FTAStatusStyle;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        ASPStatusStyle := HeaderMgt.GetASPStatusStyle(Rec."I2I E-Invoice Status");
        FTAStatusStyle := HeaderMgt.GetFTAStatusStyle(Rec."I2I FTA Status");
    end;

    var
        HeaderMgt: Codeunit "I2I E-Invoice Header Mgt.";
        ASPStatusStyle: Text;
        FTAStatusStyle: Text;
}
