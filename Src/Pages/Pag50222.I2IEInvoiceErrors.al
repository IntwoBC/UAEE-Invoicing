page 50222 "I2I E-Invoice Errors"
{
    ApplicationArea = All;
    Caption = 'E-Invoice Errors';
    PageType = ListPart;
    SourceTable = "I2I E-Invoice Error";
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Errors)
            {
                field(Severity; Rec.Severity)
                {
                    StyleExpr = SeverityStyle;
                    ToolTip = 'Specifies whether this is an error (mandatory or conditional field, blocks sending) or a warning (optional field).';
                }
                field("Line No."; Rec."Line No.")
                {
                    ToolTip = 'Specifies the line no.';
                }
                field("Source"; Rec."Source")
                {
                    ToolTip = 'Specifies the source.';
                }
                field("GETS Path"; Rec."GETS Path")
                {
                    ToolTip = 'Specifies the gets path.';
                }
                field("Error Code"; Rec."Error Code")
                {
                    ToolTip = 'Specifies the error code.';
                }
                field("Message"; Rec."Message")
                {
                    StyleExpr = SeverityStyle;
                    ToolTip = 'Specifies the message.';
                }
                field("Attempt No."; Rec."Attempt No.")
                {
                    ToolTip = 'Specifies the attempt no.';
                }
                field("Created At"; Rec."Created At")
                {
                    ToolTip = 'Specifies the created at.';
                }
            }
        }
    }

    var
        SeverityStyle: Text;

    trigger OnAfterGetRecord()
    begin
        if Rec.Severity = Rec.Severity::Warning then
            SeverityStyle := 'Ambiguous'
        else
            SeverityStyle := 'Unfavorable';
    end;
}
