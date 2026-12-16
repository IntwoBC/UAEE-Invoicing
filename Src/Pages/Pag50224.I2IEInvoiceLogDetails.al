page 50224 "I2I E-Invoice Log Details"
{
    // FactBox on E-Invoice Log Entries: the full message and the key facts of the selected entry.
    ApplicationArea = All;
    Caption = 'Details';
    PageType = CardPart;
    SourceTable = "I2I E-Invoice Log Entry";
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field("I2I Message"; Rec."I2I Message")
            {
                Caption = 'Message';
                MultiLine = true;
                ShowCaption = false;
                StyleExpr = StatusStyle;
                ToolTip = 'Specifies the full message of the entry.';
            }
            group(Facts)
            {
                ShowCaption = false;

                field("I2I Status"; Rec."I2I Status")
                {
                    Caption = 'Status After Event';
                    StyleExpr = StatusStyle;
                    ToolTip = 'Specifies the e-invoice status after this event.';
                }
                field("I2I Event Type"; Rec."I2I Event Type")
                {
                    Caption = 'Event';
                    ToolTip = 'Specifies what happened.';
                }
                field("I2I HTTP Status Code"; Rec."I2I HTTP Status Code")
                {
                    Caption = 'HTTP Status';
                    BlankZero = true;
                    ToolTip = 'Specifies the HTTP status code of the Complyance answer.';
                }
                field("I2I Transmission ID"; Rec."I2I Transmission ID")
                {
                    Caption = 'Complyance Document ID';
                    ToolTip = 'Specifies the document ID that Complyance returned.';
                }
                field(Stored; StoredText)
                {
                    Caption = 'Stored';
                    ToolTip = 'Specifies which payloads are stored for this entry: request, response and report.';
                }
            }
        }
    }

    var
        StatusStyle: Text;
        StoredText: Text;
        RequestTxt: Label 'Request';
        ResponseTxt: Label 'Response';
        ReportTxt: Label 'Report';
        NoneTxt: Label 'Nothing';

    trigger OnAfterGetRecord()
    begin
        case Rec."I2I Status" of
            Rec."I2I Status"::Processed, Rec."I2I Status"::Validated:
                StatusStyle := 'Favorable';
            Rec."I2I Status"::Error, Rec."I2I Status"::Failed, Rec."I2I Status"::Rejected, Rec."I2I Status"::"Validation Error":
                StatusStyle := 'Unfavorable';
            Rec."I2I Status"::"In Progress":
                StatusStyle := 'Ambiguous';
            else
                StatusStyle := 'Standard';
        end;

        Rec.CalcFields("I2I Request Payload", "I2I Response Payload", "I2I Report Payload");
        StoredText := '';
        if Rec."I2I Request Payload".HasValue() then
            AddStored(RequestTxt);
        if Rec."I2I Response Payload".HasValue() then
            AddStored(ResponseTxt);
        if Rec."I2I Report Payload".HasValue() then
            AddStored(ReportTxt);
        if StoredText = '' then
            StoredText := NoneTxt;
    end;

    local procedure AddStored(Name: Text)
    begin
        if StoredText <> '' then
            StoredText += ', ';
        StoredText += Name;
    end;
}
