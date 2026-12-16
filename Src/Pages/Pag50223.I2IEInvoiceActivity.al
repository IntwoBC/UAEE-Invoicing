page 50223 "I2I E-Invoice Activity"
{
    ApplicationArea = All;
    Caption = 'E-Invoice Activity';
    PageType = ListPart;
    SourceTable = "I2I E-Invoice Log Entry";
    SourceTableView = sorting("I2I Entry No.") order(descending);
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field("I2I Entry Date Time"; Rec."I2I Entry Date Time")
                {
                    ToolTip = 'Specifies the entry date time.';
                }
                field("I2I Event Type"; Rec."I2I Event Type")
                {
                    ToolTip = 'Specifies the event type.';
                }
                field("I2I Status"; Rec."I2I Status")
                {
                    ToolTip = 'Specifies the status.';
                }
                field("I2I HTTP Status Code"; Rec."I2I HTTP Status Code")
                {
                    ToolTip = 'Specifies the http status code.';
                }
                field("I2I Transmission ID"; Rec."I2I Transmission ID")
                {
                    ToolTip = 'Specifies the transmission id.';
                }
                field("I2I Message"; Rec."I2I Message")
                {
                    ToolTip = 'Specifies the message.';
                }
                field("I2I UserID"; Rec."I2I UserID")
                {
                    ToolTip = 'Specifies the userid.';
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ViewRequest)
            {
                ApplicationArea = All;
                Caption = 'View Request';
                Image = XMLFile;
                ToolTip = 'Show the request sent in this attempt';

                trigger OnAction()
                begin
                    Rec.CalcFields("I2I Request Payload");
                    ShowBlob(Rec."I2I Request Payload".HasValue(), true);
                end;
            }
            action(ViewResponse)
            {
                ApplicationArea = All;
                Caption = 'View Response';
                Image = XMLFile;
                ToolTip = 'Show the response received in this attempt';

                trigger OnAction()
                begin
                    Rec.CalcFields("I2I Response Payload");
                    ShowBlob(Rec."I2I Response Payload".HasValue(), false);
                end;
            }
            action(ViewReport)
            {
                ApplicationArea = All;
                Caption = 'View Report';
                Image = XMLFile;
                ToolTip = 'Show the report of this entry: for a status check, the PINT AE invoice XML that Complyance sent to the FTA.';

                trigger OnAction()
                var
                    PayloadViewer: Page "I2I E-Invoice Payload Viewer";
                    InStr: InStream;
                    Chunk: Text;
                    Value: Text;
                begin
                    Rec.CalcFields("I2I Report Payload");
                    if not Rec."I2I Report Payload".HasValue() then begin
                        Message('Nothing was stored for this entry.');
                        exit;
                    end;
                    Rec."I2I Report Payload".CreateInStream(InStr, TextEncoding::UTF8);
                    while not InStr.EOS() do begin
                        InStr.ReadText(Chunk);
                        Value += Chunk;
                    end;
                    PayloadViewer.SetPayload(Value);
                    PayloadViewer.RunModal();
                end;
            }
        }
    }

    local procedure ShowBlob(HasValue: Boolean; IsRequest: Boolean)
    var
        PayloadViewer: Page "I2I E-Invoice Payload Viewer";
        InStr: InStream;
        Chunk: Text;
        Value: Text;
    begin
        if not HasValue then begin
            Message('Nothing was stored for this entry.');
            exit;
        end;
        if IsRequest then
            Rec."I2I Request Payload".CreateInStream(InStr, TextEncoding::UTF8)
        else
            Rec."I2I Response Payload".CreateInStream(InStr, TextEncoding::UTF8);
        while not InStr.EOS() do begin
            InStr.ReadText(Chunk);
            Value += Chunk;
        end;
        PayloadViewer.SetPayload(Value);
        PayloadViewer.RunModal();
    end;
}
