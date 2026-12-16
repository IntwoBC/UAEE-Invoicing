page 50217 "I2I E-Invoice Log Entires"
{
    // Read-only history of every e-invoice event: sends, Complyance answers, status checks, technical errors.
    // Newest first, coloured by outcome. Long messages: a one-line preview in the list (click for the full text)
    // and the full message in the Details FactBox.
    ApplicationArea = All;
    Caption = 'E-Invoice Log Entries';
    PageType = List;
    SourceTable = "I2I E-Invoice Log Entry";
    SourceTableView = sorting("I2I Entry No.") order(descending);
    UsageCategory = Lists;
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("I2I Entry No."; Rec."I2I Entry No.")
                {
                    Caption = 'Entry No.';
                    ToolTip = 'Specifies the number of the log entry.';
                }
                field("I2I Entry Date Time"; Rec."I2I Entry Date Time")
                {
                    Caption = 'Date and Time';
                    ToolTip = 'Specifies when the event happened.';
                }
                field("I2I Document Type"; Rec."I2I Document Type")
                {
                    Caption = 'Document Type';
                    ToolTip = 'Specifies the type of the posted document.';
                }
                field("I2I Document No."; Rec."I2I Document No.")
                {
                    Caption = 'Document No.';
                    Style = Strong;
                    ToolTip = 'Specifies the number of the posted document.';
                }
                field("I2I Event Type"; Rec."I2I Event Type")
                {
                    Caption = 'Event';
                    StyleExpr = EventStyle;
                    ToolTip = 'Specifies what happened: request sent, accepted, rejected, technical error, status received and so on.';
                }
                field("I2I Status"; Rec."I2I Status")
                {
                    Caption = 'Status After Event';
                    StyleExpr = StatusStyle;
                    ToolTip = 'Specifies the e-invoice status after this event. Orange: in progress for more than 15 minutes.';
                }
                field("I2I HTTP Status Code"; Rec."I2I HTTP Status Code")
                {
                    Caption = 'HTTP Status';
                    StyleExpr = HttpStyle;
                    BlankZero = true;
                    ToolTip = 'Specifies the HTTP status code of the Complyance answer (200 = OK, 4xx = request problem, 5xx = Complyance problem).';
                }
                field(MessagePreview; MessagePreview)
                {
                    Caption = 'Message';
                    StyleExpr = StatusStyle;
                    ToolTip = 'Specifies the first part of the message. Choose it to read the full message, or see the Details FactBox.';

                    trigger OnDrillDown()
                    begin
                        ShowText(Rec."I2I Message", NoMessageMsg);
                    end;
                }
                field("I2I Attempt Count"; Rec."I2I Attempt Count")
                {
                    Caption = 'Attempt';
                    BlankZero = true;
                    ToolTip = 'Specifies how many times the document has been sent.';
                }
                field("I2I Transmission ID"; Rec."I2I Transmission ID")
                {
                    Caption = 'Complyance Document ID';
                    ToolTip = 'Specifies the document ID that Complyance returned.';
                }
                field("I2I Client Transmission ID"; Rec."I2I Client Transmission ID")
                {
                    Caption = 'Client Transmission ID';
                    Visible = false;
                    ToolTip = 'Specifies the reference that Business Central created for this send.';
                }
                field("I2I Event ID"; Rec."I2I Event ID")
                {
                    Caption = 'Event ID';
                    Visible = false;
                    ToolTip = 'Specifies the event ID of a report.';
                }
                field("I2I UserID"; Rec."I2I UserID")
                {
                    Caption = 'User ID';
                    ToolTip = 'Specifies the user who caused the event.';
                }
            }
        }
        area(FactBoxes)
        {
            part(Details; "I2I E-Invoice Log Details")
            {
                ApplicationArea = All;
                Caption = 'Details';
                SubPageLink = "I2I Entry No." = field("I2I Entry No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ShowMessage)
            {
                ApplicationArea = All;
                Caption = 'Show Full Message';
                Image = ShowMatrix;
                ToolTip = 'Read the full message of the selected entry.';

                trigger OnAction()
                begin
                    ShowText(Rec."I2I Message", NoMessageMsg);
                end;
            }
            action(ViewRequest)
            {
                ApplicationArea = All;
                Caption = 'View Request';
                Image = XMLFile;
                Enabled = HasRequestPayload;
                ToolTip = 'View the JSON that Business Central sent to Complyance.';

                trigger OnAction()
                begin
                    ShowPayload(Rec.FieldNo("I2I Request Payload"));
                end;
            }
            action(ViewResponse)
            {
                ApplicationArea = All;
                Caption = 'View Response';
                Image = XMLFile;
                Enabled = HasResponsePayload;
                ToolTip = 'View the answer that Complyance returned (submission answer or status check).';

                trigger OnAction()
                begin
                    ShowPayload(Rec.FieldNo("I2I Response Payload"));
                end;
            }
            action(ViewReport)
            {
                ApplicationArea = All;
                Caption = 'View Report';
                Image = XMLFile;
                Enabled = HasReportPayload;
                ToolTip = 'View the report of the entry: for a status check, the PINT AE invoice XML that Complyance sent to the FTA.';

                trigger OnAction()
                begin
                    ShowPayload(Rec.FieldNo("I2I Report Payload"));
                end;
            }
        }
        area(Navigation)
        {
            action(OpenEInvoice)
            {
                ApplicationArea = All;
                Caption = 'E-Invoice';
                Image = Document;
                ToolTip = 'Open the E-Invoice of this document: header, lines, errors and the Complyance result.';

                trigger OnAction()
                var
                    HeaderMgt: Codeunit "I2I E-Invoice Header Mgt.";
                begin
                    HeaderMgt.OpenEInvoice(Rec."I2I Document Type", Rec."I2I Document No.");
                end;
            }
        }
        area(Promoted)
        {
            group(Category_Process)
            {
                Caption = 'Process';

                actionref(ShowMessage_Promoted; ShowMessage) { }
                actionref(ViewRequest_Promoted; ViewRequest) { }
                actionref(ViewResponse_Promoted; ViewResponse) { }
                actionref(ViewReport_Promoted; ViewReport) { }
            }
            group(Category_Navigate)
            {
                Caption = 'Navigate';

                actionref(OpenEInvoice_Promoted; OpenEInvoice) { }
            }
        }
    }

    var
        HasRequestPayload: Boolean;
        HasResponsePayload: Boolean;
        HasReportPayload: Boolean;
        StatusStyle: Text;
        EventStyle: Text;
        HttpStyle: Text;
        MessagePreview: Text;
        NoMessageMsg: Label 'This entry has no message.';
        NoPayloadMsg: Label 'Nothing was stored for this entry.';
        PreviewLength: Integer;

    trigger OnOpenPage()
    begin
        PreviewLength := 120;
    end;

    trigger OnAfterGetRecord()
    begin
        StatusStyle := GetStatusStyle();
        EventStyle := GetEventStyle();
        HttpStyle := GetHttpStyle();
        MessagePreview := GetPreview(Rec."I2I Message");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Rec.CalcFields("I2I Request Payload", "I2I Response Payload", "I2I Report Payload");
        HasRequestPayload := Rec."I2I Request Payload".HasValue();
        HasResponsePayload := Rec."I2I Response Payload".HasValue();
        HasReportPayload := Rec."I2I Report Payload".HasValue();
    end;

    // Green = accepted / validated, red = failed, yellow = in progress, orange = stuck for more than 15 minutes.
    local procedure GetStatusStyle(): Text
    var
        LastChange: DateTime;
    begin
        case Rec."I2I Status" of
            Rec."I2I Status"::Processed, Rec."I2I Status"::Validated:
                exit('Favorable');
            Rec."I2I Status"::Error, Rec."I2I Status"::Failed, Rec."I2I Status"::Rejected, Rec."I2I Status"::"Validation Error":
                exit('Unfavorable');
            Rec."I2I Status"::"In Progress":
                begin
                    LastChange := Rec.SystemModifiedAt;
                    if LastChange = 0DT then
                        LastChange := Rec."I2I Entry Date Time";
                    if (LastChange <> 0DT) and (CurrentDateTime() > LastChange + (15 * 60 * 1000)) then
                        exit('Attention');
                    exit('Ambiguous');
                end;
        end;
        exit('Standard');
    end;

    local procedure GetEventStyle(): Text
    begin
        case Rec."I2I Event Type" of
            Rec."I2I Event Type"::Receipt, Rec."I2I Event Type"::"Report Received", Rec."I2I Event Type"::"Report Acknowledged":
                exit('Favorable');
            Rec."I2I Event Type"::"Technical Error", Rec."I2I Event Type"::"Validation Failed", Rec."I2I Event Type"::Rejected,
            Rec."I2I Event Type"::"Report Unmatched":
                exit('Unfavorable');
            Rec."I2I Event Type"::"Request Sent":
                exit('StrongAccent');
            Rec."I2I Event Type"::Reset, Rec."I2I Event Type"::Created:
                exit('Subordinate');
        end;
        exit('Standard');
    end;

    local procedure GetHttpStyle(): Text
    begin
        case true of
            Rec."I2I HTTP Status Code" = 0:
                exit('Subordinate');
            (Rec."I2I HTTP Status Code" >= 200) and (Rec."I2I HTTP Status Code" < 300):
                exit('Favorable');
            Rec."I2I HTTP Status Code" >= 400:
                exit('Unfavorable');
        end;
        exit('Standard');
    end;

    // First line, cut to PreviewLength characters with an ellipsis.
    local procedure GetPreview(FullText: Text): Text
    var
        LineEnd: Integer;
    begin
        LineEnd := StrPos(FullText, '\');
        if LineEnd > 1 then
            FullText := CopyStr(FullText, 1, LineEnd - 1);
        if StrLen(FullText) <= PreviewLength then
            exit(FullText);
        exit(CopyStr(FullText, 1, PreviewLength) + '...');
    end;

    local procedure ShowPayload(BlobFieldNo: Integer)
    var
        LogEntry: Record "I2I E-Invoice Log Entry";
        RecRef: RecordRef;
        BlobRef: FieldRef;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Line: Text;
        Value: Text;
        LineBreak: Text[2];
    begin
        LogEntry.Get(Rec."I2I Entry No.");
        RecRef.GetTable(LogEntry);
        BlobRef := RecRef.Field(BlobFieldNo);
        BlobRef.CalcField();
        TempBlob.FromFieldRef(BlobRef);
        if not TempBlob.HasValue() then begin
            Message(NoPayloadMsg);
            exit;
        end;
        LineBreak[1] := 13;
        LineBreak[2] := 10;
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        while not InStr.EOS() do begin
            InStr.ReadText(Line);
            if Value <> '' then
                Value += LineBreak;
            Value += Line;
        end;
        ShowText(Value, NoPayloadMsg);
    end;

    local procedure ShowText(Value: Text; EmptyMsg: Text)
    var
        PayloadViewer: Page "I2I E-Invoice Payload Viewer";
    begin
        if Value = '' then begin
            Message(EmptyMsg);
            exit;
        end;
        PayloadViewer.SetPayload(Value);
        PayloadViewer.RunModal();
    end;
}
