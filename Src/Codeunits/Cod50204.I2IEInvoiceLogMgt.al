codeunit 50204 "I2I E-Invoice Log Mgt."
{
    Permissions = tabledata "I2I E-Invoice Log Entry" = RIM;

    procedure StartEntry(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]): Integer
    var
        LogEntry: Record "I2I E-Invoice Log Entry";
    begin
        LogEntry.SetRange("I2I Document Type", DocumentType);
        LogEntry.SetRange("I2I Document No.", DocumentNo);
        if LogEntry.FindLast() then begin
            if LogEntry."I2I Status" = LogEntry."I2I Status"::"In Progress" then begin
                LogEntry."I2I Attempt Count" += 1;
                LogEntry.Modify();
                exit(LogEntry."I2I Entry No.");
            end;

            LogEntry."I2I Attempt Count" += 1;
            LogEntry."I2I HTTP Status Code" := 0;
            Clear(LogEntry."I2I Transmission ID");
            Clear(LogEntry."I2I Event ID");
            Clear(LogEntry."I2I Message");
            Clear(LogEntry."I2I Request Payload");
            Clear(LogEntry."I2I Response Payload");
            Clear(LogEntry."I2I Report Payload");
        end else begin
            LogEntry.Reset();
            LogEntry.Init();
            LogEntry."I2I Entry No." := 0;
            LogEntry."I2I Document Type" := DocumentType;
            LogEntry."I2I Document No." := DocumentNo;
            LogEntry."I2I Attempt Count" := 1;
            LogEntry.Insert(true);
        end;

        LogEntry."I2I Client Transmission ID" := CopyStr(DocumentNo + '-' + DelChr(Format(CreateGuid()), '=', '{}'), 1, MaxStrLen(LogEntry."I2I Client Transmission ID"));
        LogEntry."I2I Event Type" := LogEntry."I2I Event Type"::Created;
        LogEntry."I2I Status" := LogEntry."I2I Status"::"In Progress";
        LogEntry.Modify();
        exit(LogEntry."I2I Entry No.");
    end;

    procedure UpdateEntry(EntryNo: Integer; EventType: Enum "I2I E-Invoice Event Type"; Status: Enum "I2I E-Invoice Status"; HTTPStatusCode: Integer; TransmissionID: Text; MessageText: Text; RequestPayload: Text; ResponsePayload: Text)
    var
        LogEntry: Record "I2I E-Invoice Log Entry";
        OutStr: OutStream;
    begin
        LogEntry.Get(EntryNo);
        LogEntry."I2I Event Type" := EventType;
        LogEntry."I2I Status" := Status;
        if HTTPStatusCode <> 0 then
            LogEntry."I2I HTTP Status Code" := HTTPStatusCode;
        if TransmissionID <> '' then
            LogEntry."I2I Transmission ID" := CopyStr(TransmissionID, 1, MaxStrLen(LogEntry."I2I Transmission ID"));
        LogEntry."I2I Message" := CopyStr(MessageText, 1, MaxStrLen(LogEntry."I2I Message"));
        if RequestPayload <> '' then begin
            LogEntry."I2I Request Payload".CreateOutStream(OutStr, TextEncoding::UTF8);
            OutStr.WriteText(RequestPayload);
        end;
        if ResponsePayload <> '' then begin
            LogEntry."I2I Response Payload".CreateOutStream(OutStr, TextEncoding::UTF8);
            OutStr.WriteText(ResponsePayload);
        end;
        LogEntry.Modify(true);
    end;

    procedure HasTechnicalRetriesRemaining(EntryNo: Integer): Boolean
    var
        LogEntry: Record "I2I E-Invoice Log Entry";
        Setup: Record "I2I E-Invoice Setup";
    begin
        if not Setup.Get() then
            exit(false);
        LogEntry.Get(EntryNo);
        exit(LogEntry."I2I Attempt Count" <= Setup."I2I Max Technical Retries");
    end;

    procedure ResetDocumentForRetry(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20])
    var
        LogEntry: Record "I2I E-Invoice Log Entry";
    begin
        LogEntry.SetRange("I2I Document Type", DocumentType);
        LogEntry.SetRange("I2I Document No.", DocumentNo);
        if not LogEntry.FindLast() then begin
            LogEntry.Init();
            LogEntry."I2I Entry No." := 0;
            LogEntry."I2I Document Type" := DocumentType;
            LogEntry."I2I Document No." := DocumentNo;
            LogEntry.Insert(true);
        end;

        if LogEntry."I2I Status" = LogEntry."I2I Status"::"In Progress" then
            LogEntry."I2I Message" := ResetInProgressMsg
        else
            LogEntry."I2I Message" := ResetForRetryMsg;
        LogEntry."I2I Event Type" := LogEntry."I2I Event Type"::Reset;
        LogEntry."I2I Status" := LogEntry."I2I Status"::Open;
        LogEntry."I2I Attempt Count" := 0;
        LogEntry.Modify(true);
    end;

    procedure InsertStatusEntry(SendEntryNo: Integer; Status: Enum "I2I E-Invoice Status"; MessageText: Text; ResponseText: Text; InvoiceXml: Text): Integer
    var
        StatusEntry: Record "I2I E-Invoice Log Entry";
        OutStr: OutStream;
        EntryNo: Integer;
    begin
        if InvoiceXml <> '' then
            EntryNo := InsertReportEntry(SendEntryNo, Status, MessageText, InvoiceXml, '')
        else
            EntryNo := InsertReportEntry(SendEntryNo, Status, MessageText, '', '');
        StatusEntry.Get(EntryNo);
        StatusEntry."I2I Response Payload".CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText(ResponseText);
        StatusEntry.Modify(true);
        exit(EntryNo);
    end;

    procedure InsertReportEntry(SendEntryNo: Integer; Status: Enum "I2I E-Invoice Status"; MessageText: Text; ReportText: Text; EventID: Text): Integer
    var
        ReportEntry: Record "I2I E-Invoice Log Entry";
        OutStr: OutStream;
    begin
        ReportEntry.Get(SendEntryNo);
        ReportEntry."I2I Event Type" := ReportEntry."I2I Event Type"::"Report Received";
        ReportEntry."I2I Status" := Status;
        ReportEntry."I2I HTTP Status Code" := 200;
        ReportEntry."I2I Event ID" := CopyStr(EventID, 1, MaxStrLen(ReportEntry."I2I Event ID"));
        ReportEntry."I2I Message" := CopyStr(MessageText, 1, MaxStrLen(ReportEntry."I2I Message"));
        if ReportText <> '' then begin
            ReportEntry."I2I Report Payload".CreateOutStream(OutStr, TextEncoding::UTF8);
            OutStr.WriteText(ReportText);
        end;
        ReportEntry.Modify(true);
        exit(ReportEntry."I2I Entry No.");
    end;

    var
        ResetForRetryMsg: Label 'Document manually reset to Open for Job Queue processing.';
        ResetInProgressMsg: Label 'Previous in-progress attempt closed by a manual reset.';
}