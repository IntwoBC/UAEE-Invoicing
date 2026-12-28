codeunit 50206 "I2I E-Invoice Report Job"
{
    Permissions = tabledata "Sales Invoice Header" = RM, tabledata "Sales Cr.Memo Header" = RM, tabledata "I2I E-Invoice Log Entry" = RIM;

    trigger OnRun()
    var
        LogEntry: Record "I2I E-Invoice Log Entry";
        EntryNos: List of [Integer];
        EntryNo: Integer;
        Helper: Codeunit "I2I E-Inv. Data Helper";
    begin
        // Nothing is asked from Complyance while e-invoicing is switched off on E-Invoice Setup.
        if not Helper.IsEnabled() then
            exit;
        LogEntry.SetRange("I2I Status", LogEntry."I2I Status"::"In Progress");
        LogEntry.SetFilter("I2I Transmission ID", '<>%1', '');
        if LogEntry.FindSet() then
            repeat
                EntryNos.Add(LogEntry."I2I Entry No.");
            until (LogEntry.Next() = 0) or (EntryNos.Count() >= 50);

        foreach EntryNo in EntryNos do
            CheckDocumentStatus(EntryNo);
    end;

    procedure CheckDocument(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]): Boolean
    var
        LogEntry: Record "I2I E-Invoice Log Entry";
        Helper: Codeunit "I2I E-Inv. Data Helper";
    begin
        Helper.TestDocumentInScope(DocumentType, DocumentNo);
        LogEntry.SetRange("I2I Document Type", DocumentType);
        LogEntry.SetRange("I2I Document No.", DocumentNo);
        LogEntry.SetRange("I2I Status", LogEntry."I2I Status"::"In Progress");
        LogEntry.SetFilter("I2I Transmission ID", '<>%1', '');
        if LogEntry.FindLast() then begin
            CheckDocumentStatus(LogEntry."I2I Entry No.");
            exit(true);
        end;
        exit(RefreshDocument(DocumentType, DocumentNo));
    end;

    local procedure RefreshDocument(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]): Boolean
    var
        LogEntry: Record "I2I E-Invoice Log Entry";
        EInvoiceHeader: Record "I2I E-Invoice Header";
        APIClient: Codeunit "I2I E-Invoice API Client";
        LogMgt: Codeunit "I2I E-Invoice Log Mgt.";
        HeaderMgt: Codeunit "I2I E-Invoice Header Mgt.";
        Status: Enum "I2I E-Invoice Status";
        DocumentId: Text;
        ResponseText: Text;
        State: Text;
        HTTPStatusCode: Integer;
        SendEntryNo: Integer;
        IsTerminal: Boolean;
        UnreadableReason: Text;
    begin
        LogEntry.SetRange("I2I Document Type", DocumentType);
        LogEntry.SetRange("I2I Document No.", DocumentNo);
        LogEntry.SetFilter("I2I Transmission ID", '<>%1', '');
        if LogEntry.FindLast() then begin
            SendEntryNo := LogEntry."I2I Entry No.";
            DocumentId := LogEntry."I2I Transmission ID";
        end;
        if DocumentId = '' then
            if HeaderMgt.FindHeader(DocumentType, DocumentNo, EInvoiceHeader) then
                DocumentId := HeaderMgt.RecoverDocumentId(EInvoiceHeader);
        if DocumentId = '' then
            exit(false);

        HTTPStatusCode := APIClient.GetDocumentStatus(DocumentId, ResponseText);
        if HTTPStatusCode <> 200 then
            Error(StatusCheckFailedErr, DocumentType, DocumentNo, APIClient.ExplainHttpFailure(HTTPStatusCode, ResponseText));
        if not ReadState(ResponseText, State, IsTerminal, UnreadableReason) then begin
            HeaderMgt.RecordUnreadableStatus(DocumentType, DocumentNo, ResponseText, UnreadableReason);
            Commit();
            Error(StatusUnreadableErr, DocumentType, DocumentNo, UnreadableReason);
        end;

        Status := HeaderMgt.GetPostedStatus(DocumentType, DocumentNo);
        if IsTerminal then begin
            Status := MapState(State);
            HeaderMgt.RecordFinalState(DocumentType, DocumentNo, State, ResponseText, StrSubstNo(FinalStateMsg, State) + HeaderMgt.GetGovernmentSummary(ResponseText));
            HeaderMgt.SetPostedStatus(DocumentType, DocumentNo, Status);
        end;
        HeaderMgt.RecordStatusCheck(DocumentType, DocumentNo, ResponseText);
        if SendEntryNo <> 0 then
            LogMgt.InsertStatusEntry(SendEntryNo, Status, StrSubstNo(RefreshedMsg, State) + HeaderMgt.GetGovernmentSummary(ResponseText), ResponseText, ExtractInvoiceXml(ResponseText));
        Commit();
        exit(true);
    end;

    local procedure CheckDocumentStatus(EntryNo: Integer)
    var
        LogEntry: Record "I2I E-Invoice Log Entry";
        APIClient: Codeunit "I2I E-Invoice API Client";
        LogMgt: Codeunit "I2I E-Invoice Log Mgt.";
        HeaderMgt: Codeunit "I2I E-Invoice Header Mgt.";
        Status: Enum "I2I E-Invoice Status";
        ResponseText: Text;
        State: Text;
        MessageText: Text;
        HTTPStatusCode: Integer;
        ReportEntryNo: Integer;
        IsTerminal: Boolean;
        UnreadableReason: Text;
    begin
        LogEntry.Get(EntryNo);
        HTTPStatusCode := APIClient.GetDocumentStatus(LogEntry."I2I Transmission ID", ResponseText);

        if HTTPStatusCode = 404 then begin
            Status := Status::Error;
            MessageText := StrSubstNo(NotFoundMsg, LogEntry."I2I Transmission ID");
        end else begin
            if HTTPStatusCode <> 200 then
                exit;
            if not ReadState(ResponseText, State, IsTerminal, UnreadableReason) then
                exit;
            if not IsTerminal then begin
                HeaderMgt.RecordStatusCheck(LogEntry."I2I Document Type", LogEntry."I2I Document No.", ResponseText);
                MessageText := StrSubstNo(RefreshedMsg, State) + HeaderMgt.GetGovernmentSummary(ResponseText);
                LogMgt.InsertStatusEntry(EntryNo, Status::"In Progress", MessageText, ResponseText, ExtractInvoiceXml(ResponseText));
                Commit();
                exit;
            end;
            Status := MapState(State);
            MessageText := StrSubstNo(FinalStateMsg, State) + HeaderMgt.GetGovernmentSummary(ResponseText);
        end;

        ReportEntryNo := LogMgt.InsertStatusEntry(EntryNo, Status, MessageText, ResponseText, ExtractInvoiceXml(ResponseText));
        SetDocumentStatus(LogEntry."I2I Document Type", LogEntry."I2I Document No.", ReportEntryNo, Status);
        if HTTPStatusCode = 404 then
            HeaderMgt.RecordTechnicalError(LogEntry."I2I Document Type", LogEntry."I2I Document No.", HTTPStatusCode, MessageText)
        else begin
            HeaderMgt.RecordFinalState(LogEntry."I2I Document Type", LogEntry."I2I Document No.", State, ResponseText, MessageText);
            HeaderMgt.RecordStatusCheck(LogEntry."I2I Document Type", LogEntry."I2I Document No.", ResponseText);
        end;
        Commit();
    end;

    local procedure ExtractInvoiceXml(ResponseText: Text): Text
    var
        Base64Convert: Codeunit "Base64 Convert";
        ResponseJSON: JsonObject;
        Token: JsonToken;
    begin
        if not ResponseJSON.ReadFrom(ResponseText) then
            exit('');
        if not ResponseJSON.SelectToken('success.data.artifacts.invoiceXmlBase64', Token) then
            if not ResponseJSON.SelectToken('data.artifacts.invoiceXmlBase64', Token) then
            if not ResponseJSON.SelectToken('artifacts.invoiceXmlBase64', Token) then
                exit('');
        if not Token.IsValue() then
            exit('');
        if Token.AsValue().IsNull() then
            exit('');
        exit(Base64Convert.FromBase64(Token.AsValue().AsText()));
    end;

    local procedure ReadState(ResponseText: Text; var State: Text; var IsTerminal: Boolean; var Reason: Text): Boolean
    var
        HeaderMgt: Codeunit "I2I E-Invoice Header Mgt.";
        ResponseJSON: JsonObject;
        DataJSON: JsonObject;
        Token: JsonToken;
        UserFacingStatus: Text;
    begin
        State := '';
        IsTerminal := false;
        Reason := '';
        if not ResponseJSON.ReadFrom(ResponseText) then begin
            Reason := StrSubstNo(NotJsonReasonTxt, StrLen(ResponseText), CopyStr(ResponseText, 1, 200));
            exit(false);
        end;
        DataJSON := ResponseJSON;
        if ResponseJSON.Get('success', Token) then
            if Token.IsObject() then
                DataJSON := Token.AsObject();
        if DataJSON.Get('data', Token) then
            if Token.IsObject() then
                DataJSON := Token.AsObject();

        State := HeaderMgt.GetComplyanceState(DataJSON);
        if DataJSON.SelectToken('government.currentStatus.userFacingStatus', Token) then
            if Token.IsValue() then
                if not Token.AsValue().IsNull() then
                    UserFacingStatus := Token.AsValue().AsText();
        if LowerCase(UserFacingStatus) in ['invalid', 'rejected', 'failed'] then begin
            State := UserFacingStatus;
            IsTerminal := true;
        end;
        if DataJSON.Get('isTerminal', Token) then
            if Token.IsValue() then
                if not Token.AsValue().IsNull() then
                    if not IsTerminal then
                        IsTerminal := Token.AsValue().AsBoolean();
        if State = '' then
            Reason := StrSubstNo(NoStateReasonTxt, JoinKeys(DataJSON));
        exit(State <> '');
    end;

    local procedure JoinKeys(Source: JsonObject): Text
    var
        KeyName: Text;
        Keys: Text;
    begin
        foreach KeyName in Source.Keys() do begin
            if Keys <> '' then
                Keys += ', ';
            Keys += KeyName;
        end;
        exit(Keys);
    end;

    local procedure MapState(State: Text): Enum "I2I E-Invoice Status"
    var
        LowerState: Text;
    begin
        LowerState := LowerCase(State);
        if (StrPos(LowerState, 'fail') > 0) or (StrPos(LowerState, 'reject') > 0) or (StrPos(LowerState, 'error') > 0) or
           (StrPos(LowerState, 'invalid') > 0) or (StrPos(LowerState, 'cancel') > 0)
        then
            exit(Enum::"I2I E-Invoice Status"::Failed);
        exit(Enum::"I2I E-Invoice Status"::Processed);
    end;

    local procedure SetDocumentStatus(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]; EntryNo: Integer; Status: Enum "I2I E-Invoice Status")
    var
        LogEntry: Record "I2I E-Invoice Log Entry";
        InvoiceHeader: Record "Sales Invoice Header";
        CreditMemoHeader: Record "Sales Cr.Memo Header";
    begin
        LogEntry.SetRange("I2I Document Type", DocumentType);
        LogEntry.SetRange("I2I Document No.", DocumentNo);
        if LogEntry.FindLast() then
            if LogEntry."I2I Entry No." <> EntryNo then
                exit;

        case DocumentType of
            DocumentType::Invoice:
                if InvoiceHeader.Get(DocumentNo) then begin
                    InvoiceHeader."I2I E-Invoice Status" := Status;
                    InvoiceHeader.Modify();
                end;
            DocumentType::"Credit Memo":
                if CreditMemoHeader.Get(DocumentNo) then begin
                    CreditMemoHeader."I2I E-Invoice Status" := Status;
                    CreditMemoHeader.Modify();
                end;
        end;
    end;

    var
        FinalStateMsg: Label 'Complyance final status: %1', Comment = '%1 = Complyance state';
        RefreshedMsg: Label 'Status refreshed. Complyance state: %1', Comment = '%1 = Complyance state';
        StatusCheckFailedErr: Label 'The status of %1 %2 could not be checked. %3', Comment = '%1 = document type, %2 = no., %3 = explanation';
        StatusUnreadableErr: Label 'Complyance answered for %1 %2, but Business Central could not read the status: %3 The answer is saved as Response JSON on the E-Invoice.', Comment = '%1 = document type, %2 = no., %3 = reason';
        NotJsonReasonTxt: Label 'the answer is not valid JSON (%1 characters, it starts with: %2).', Comment = '%1 = length, %2 = start of the answer';
        NoStateReasonTxt: Label 'the answer has no "state" field (fields found: %1).', Comment = '%1 = field names';
        NotFoundMsg: Label 'Complyance has no document with ID %1.', Comment = '%1 = document id';
}
