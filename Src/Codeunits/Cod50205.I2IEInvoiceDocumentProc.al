codeunit 50205 "I2I E-Invoice Doc. Processor"
{
    TableNo = "I2I E-Invoice Log Entry";
    Permissions = tabledata "Sales Invoice Header" = RM, tabledata "Sales Cr.Memo Header" = RM, tabledata "I2I E-Invoice Log Entry" = R;

    trigger OnRun()
    begin
        case Rec."I2I Document Type" of
            Enum::"Sales Document Type"::Invoice:
                ProcessInvoice(Rec."I2I Entry No.", Rec."I2I Document No.", Rec."I2I Client Transmission ID");
            Enum::"Sales Document Type"::"Credit Memo":
                ProcessCreditMemo(Rec."I2I Entry No.", Rec."I2I Document No.", Rec."I2I Client Transmission ID");
            else
                Error('Unsupported e-invoice document type %1.', Rec."I2I Document Type");
        end;
    end;

    local procedure ProcessInvoice(EntryNo: Integer; DocumentNo: Code[20]; ClientTransmissionID: Text[100])
    var
        HeaderMgt: Codeunit "I2I E-Invoice Header Mgt.";
        LogMgt: Codeunit "I2I E-Invoice Log Mgt.";
        JSONText: Text;
    begin
        if not HeaderMgt.RefreshSnapshot(Enum::"Sales Document Type"::Invoice, DocumentNo) then begin
            SetDocumentStatus(Enum::"Sales Document Type"::Invoice, DocumentNo, Enum::"I2I E-Invoice Status"::"Validation Error");
            LogMgt.UpdateEntry(EntryNo, Enum::"I2I E-Invoice Event Type"::"Validation Failed", Enum::"I2I E-Invoice Status"::"Validation Error", 0, '', HeaderMgt.GetErrorSummary(Enum::"Sales Document Type"::Invoice, DocumentNo), '', '');
            Commit();
            exit;
        end;

        if not TryBuildInvoiceJSON(DocumentNo, JSONText) then begin
            MarkBuildFailed(Enum::"Sales Document Type"::Invoice, DocumentNo, EntryNo, GetLastErrorText());
            exit;
        end;
        SubmitDocument(EntryNo, DocumentNo, ClientTransmissionID, JSONText, Enum::"Sales Document Type"::Invoice);
    end;

    local procedure ProcessCreditMemo(EntryNo: Integer; DocumentNo: Code[20]; ClientTransmissionID: Text[100])
    var
        HeaderMgt: Codeunit "I2I E-Invoice Header Mgt.";
        LogMgt: Codeunit "I2I E-Invoice Log Mgt.";
        JSONText: Text;
    begin
        if not HeaderMgt.RefreshSnapshot(Enum::"Sales Document Type"::"Credit Memo", DocumentNo) then begin
            SetDocumentStatus(Enum::"Sales Document Type"::"Credit Memo", DocumentNo, Enum::"I2I E-Invoice Status"::"Validation Error");
            LogMgt.UpdateEntry(EntryNo, Enum::"I2I E-Invoice Event Type"::"Validation Failed", Enum::"I2I E-Invoice Status"::"Validation Error", 0, '', HeaderMgt.GetErrorSummary(Enum::"Sales Document Type"::"Credit Memo", DocumentNo), '', '');
            Commit();
            exit;
        end;

        if not TryBuildCreditMemoJSON(DocumentNo, JSONText) then begin
            MarkBuildFailed(Enum::"Sales Document Type"::"Credit Memo", DocumentNo, EntryNo, GetLastErrorText());
            exit;
        end;
        SubmitDocument(EntryNo, DocumentNo, ClientTransmissionID, JSONText, Enum::"Sales Document Type"::"Credit Memo");
    end;

    [TryFunction]
    local procedure TryBuildInvoiceJSON(DocumentNo: Code[20]; var JSONText: Text)
    var
        JSONBuilder: Codeunit "I2I E-Inv. JSON Builder";
    begin
        JSONText := JSONBuilder.BuildInvoiceJSON(DocumentNo);
    end;

    [TryFunction]
    local procedure TryBuildCreditMemoJSON(DocumentNo: Code[20]; var JSONText: Text)
    var
        JSONBuilder: Codeunit "I2I E-Inv. JSON Builder";
    begin
        JSONText := JSONBuilder.BuildCrMemoJSON(DocumentNo);
    end;

    local procedure MarkBuildFailed(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]; EntryNo: Integer; ErrorMessage: Text)
    var
        InvoiceHeader: Record "Sales Invoice Header";
        CreditMemoHeader: Record "Sales Cr.Memo Header";
        LogMgt: Codeunit "I2I E-Invoice Log Mgt.";
    begin
        case DocumentType of
            DocumentType::Invoice:
                begin
                    InvoiceHeader.Get(DocumentNo);
                    InvoiceHeader."I2I E-Invoice Status" := InvoiceHeader."I2I E-Invoice Status"::Error;
                    InvoiceHeader.Modify();
                end;
            DocumentType::"Credit Memo":
                begin
                    CreditMemoHeader.Get(DocumentNo);
                    CreditMemoHeader."I2I E-Invoice Status" := CreditMemoHeader."I2I E-Invoice Status"::Error;
                    CreditMemoHeader.Modify();
                end;
        end;

        LogMgt.UpdateEntry(EntryNo, Enum::"I2I E-Invoice Event Type"::"Validation Failed", Enum::"I2I E-Invoice Status"::Error, 0, '', ErrorMessage, '', '');
        Commit();
    end;

    local procedure SubmitDocument(EntryNo: Integer; DocumentNo: Code[20]; ClientTransmissionID: Text[100]; JSONText: Text; DocumentType: Enum "Sales Document Type")
    var
        LogMgt: Codeunit "I2I E-Invoice Log Mgt.";
        ResponseText: Text;
        HTTPStatusCode: Integer;
        EventType: Enum "I2I E-Invoice Event Type";
    begin
        JSONText := ApplyPayloadNesting(JSONText);
        LogMgt.UpdateEntry(EntryNo, EventType::"Request Sent", Enum::"I2I E-Invoice Status"::"In Progress", 0, '', '', JSONText, '');
        Commit();

        HTTPStatusCode := EInvoiceAPI.SubmitDocument(JSONText, ResponseText);
        HandleResponse(EntryNo, DocumentNo, DocumentType, HTTPStatusCode, JSONText, ResponseText);
    end;

    local procedure HandleResponse(EntryNo: Integer; DocumentNo: Code[20]; DocumentType: Enum "Sales Document Type"; HTTPStatusCode: Integer; RequestPayload: Text; ResponsePayload: Text)
    var
        Setup: Record "I2I E-Invoice Setup";
        HeaderMgt: Codeunit "I2I E-Invoice Header Mgt.";
        LogMgt: Codeunit "I2I E-Invoice Log Mgt.";
        ReportJob: Codeunit "I2I E-Invoice Report Job";
        EInvoiceHeader: Record "I2I E-Invoice Header";
        LogEntry: Record "I2I E-Invoice Log Entry";
        EventType: Enum "I2I E-Invoice Event Type";
        DocumentStatus: Enum "I2I E-Invoice Status";
        LogStatus: Enum "I2I E-Invoice Status";
        TransmissionID: Text;
        MessageText: Text;
        IsDuplicateDocument: Boolean;
    begin
        if not Setup.Get() then
            Clear(Setup);

        TransmissionID := ReadText(ResponsePayload, 'documentId');
        IsDuplicateDocument := IsDuplicateDocumentError(ResponsePayload);
        if IsDuplicateDocument and (TransmissionID = '') then
            if HeaderMgt.FindHeader(DocumentType, DocumentNo, EInvoiceHeader) then
                TransmissionID := HeaderMgt.RecoverDocumentId(EInvoiceHeader);
        if IsDuplicateDocument and (TransmissionID = '') then begin
            LogEntry.SetRange("I2I Document Type", DocumentType);
            LogEntry.SetRange("I2I Document No.", DocumentNo);
            LogEntry.SetFilter("I2I Transmission ID", '<>%1', '');
            if LogEntry.FindLast() then
                TransmissionID := LogEntry."I2I Transmission ID";
        end;

        case HTTPStatusCode of
            200, 201, 202:
                if Setup."I2I Purpose" = Setup."I2I Purpose"::validate then begin
                    if ReadBoolean(ResponsePayload, 'valid') then begin
                        EventType := EventType::Receipt;
                        DocumentStatus := DocumentStatus::Validated;
                        LogStatus := LogStatus::Validated;
                        MessageText := 'Passed Complyance validation (Purpose = validate, nothing was stored or reported). ' + ReadErrors(ResponsePayload, 'warnings');
                    end else begin
                        EventType := EventType::Rejected;
                        DocumentStatus := DocumentStatus::Rejected;
                        LogStatus := LogStatus::Rejected;
                        MessageText := 'Complyance validation failed: ' + ReadErrors(ResponsePayload, 'errors');
                    end;
                end else begin
                    EventType := EventType::Receipt;
                    if TransmissionID <> '' then begin
                        DocumentStatus := DocumentStatus::"In Progress";
                        LogStatus := LogStatus::"In Progress";
                        MessageText := StrSubstNo('Accepted by Complyance. Document ID %1. Status is checked by the REPORT job.', TransmissionID);
                    end else begin
                        DocumentStatus := DocumentStatus::Processed;
                        LogStatus := LogStatus::Processed;
                        MessageText := 'Accepted by Complyance (no document ID returned, so the status cannot be polled).';
                    end;
                end;
            422:
                begin
                    EventType := EventType::Rejected;
                    DocumentStatus := DocumentStatus::Rejected;
                    LogStatus := LogStatus::Rejected;
                    MessageText := 'Complyance validation failed: ' + ReadErrors(ResponsePayload, 'errors');
                end;
            400, 413, 415:
                begin
                    EventType := EventType::Rejected;
                    DocumentStatus := DocumentStatus::Error;
                    LogStatus := LogStatus::Error;
                    MessageText := EInvoiceAPI.ExplainHttpFailure(HTTPStatusCode, ResponsePayload);
                end;
            401, 403:
                begin
                    EventType := EventType::"Technical Error";
                    DocumentStatus := DocumentStatus::Error;
                    LogStatus := LogStatus::Error;
                    MessageText := EInvoiceAPI.ExplainHttpFailure(HTTPStatusCode, ResponsePayload);
                end;
            else begin
                EventType := EventType::"Technical Error";
                MessageText := EInvoiceAPI.ExplainHttpFailure(HTTPStatusCode, ResponsePayload);
                if ((HTTPStatusCode = 0) or (HTTPStatusCode = 408) or (HTTPStatusCode = 429) or (HTTPStatusCode >= 500)) and LogMgt.HasTechnicalRetriesRemaining(EntryNo) then begin
                    DocumentStatus := DocumentStatus::Open;
                    LogStatus := LogStatus::"In Progress";
                end else begin
                    DocumentStatus := DocumentStatus::Error;
                    LogStatus := LogStatus::Error;
                end;
            end;
        end;

        if IsDuplicateDocument and (TransmissionID <> '') then begin
            EventType := EventType::Receipt;
            DocumentStatus := DocumentStatus::"In Progress";
            LogStatus := LogStatus::"In Progress";
            MessageText := 'Checking the existing Complyance submission for its current status.';
        end;

        SetDocumentStatus(DocumentType, DocumentNo, DocumentStatus);
        LogMgt.UpdateEntry(EntryNo, EventType, LogStatus, HTTPStatusCode, TransmissionID, MessageText, '', ResponsePayload);
        HeaderMgt.RecordSubmission(DocumentType, DocumentNo, RequestPayload, ResponsePayload, HTTPStatusCode, TransmissionID, MessageText,
            IsDuplicateDocument and (TransmissionID <> ''));
        Commit();
        if IsDuplicateDocument and (TransmissionID <> '') then
            ReportJob.CheckDocument(DocumentType, DocumentNo);
    end;

    local procedure IsDuplicateDocumentError(ResponsePayload: Text): Boolean
    begin
        exit(LowerCase(ReadErrors(ResponsePayload, 'errors')).Contains('already exists in the system'));
    end;

    local procedure ApplyPayloadNesting(JSONText: Text): Text
    var
        Setup: Record "I2I E-Invoice Setup";
        Envelope: JsonObject;
        Wrapper: JsonObject;
        PayloadToken: JsonToken;
        Result: Text;
    begin
        if not Setup.Get() then
            exit(JSONText);
        if not Setup."I2I Nest Payload" then
            exit(JSONText);
        if not Envelope.ReadFrom(JSONText) then
            exit(JSONText);
        if not Envelope.Get('payload', PayloadToken) then
            exit(JSONText);
        Wrapper.Add('payload', PayloadToken.Clone());
        Envelope.Replace('payload', Wrapper);
        Envelope.WriteTo(Result);
        exit(Result);
    end;

    local procedure SetDocumentStatus(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]; DocumentStatus: Enum "I2I E-Invoice Status")
    var
        InvoiceHeader: Record "Sales Invoice Header";
        CreditMemoHeader: Record "Sales Cr.Memo Header";
    begin
        case DocumentType of
            DocumentType::Invoice:
                begin
                    InvoiceHeader.Get(DocumentNo);
                    InvoiceHeader."I2I E-Invoice Status" := DocumentStatus;
                    InvoiceHeader.Modify();
                end;
            DocumentType::"Credit Memo":
                begin
                    CreditMemoHeader.Get(DocumentNo);
                    CreditMemoHeader."I2I E-Invoice Status" := DocumentStatus;
                    CreditMemoHeader.Modify();
                end;
        end;
    end;

    local procedure GetResponseToken(ResponsePayload: Text; PropertyName: Text; var Token: JsonToken): Boolean
    var
        ResponseJSON: JsonObject;
        DataToken: JsonToken;
    begin
        if not ResponseJSON.ReadFrom(ResponsePayload) then
            exit(false);
        if ResponseJSON.Get('success', DataToken) then
            if DataToken.IsObject() then
                ResponseJSON := DataToken.AsObject();
        if ResponseJSON.Get(PropertyName, Token) then
            exit(true);
        if ResponseJSON.Get('data', DataToken) then
            if DataToken.IsObject() then
                exit(DataToken.AsObject().Get(PropertyName, Token));
        exit(false);
    end;

    local procedure ReadText(ResponsePayload: Text; PropertyName: Text): Text
    var
        Token: JsonToken;
    begin
        if not GetResponseToken(ResponsePayload, PropertyName, Token) then
            exit('');
        if not Token.IsValue() then
            exit('');
        if Token.AsValue().IsNull() then
            exit('');
        exit(Token.AsValue().AsText());
    end;

    local procedure ReadBoolean(ResponsePayload: Text; PropertyName: Text): Boolean
    var
        Token: JsonToken;
    begin
        if not GetResponseToken(ResponsePayload, PropertyName, Token) then
            exit(false);
        if not Token.IsValue() then
            exit(false);
        if Token.AsValue().IsNull() then
            exit(false);
        exit(Token.AsValue().AsBoolean());
    end;

    local procedure ReadErrors(ResponsePayload: Text; PropertyName: Text): Text
    var
        Token: JsonToken;
        ErrorToken: JsonToken;
        ErrorObject: JsonObject;
        ValueToken: JsonToken;
        Line: Text;
        Result: Text;
    begin
        if (not GetResponseToken(ResponsePayload, PropertyName, Token)) or (not Token.IsArray()) then begin
            if PropertyName = 'errors' then
                exit(CopyStr(ResponsePayload, 1, 1000));
            exit('');
        end;
        foreach ErrorToken in Token.AsArray() do begin
            Line := '';
            if ErrorToken.IsObject() then begin
                ErrorObject := ErrorToken.AsObject();
                if ErrorObject.Get('getsPath', ValueToken) then
                    if ValueToken.IsValue() then
                        if not ValueToken.AsValue().IsNull() then
                            Line := ValueToken.AsValue().AsText() + ': ';
                if ErrorObject.Get('message', ValueToken) then
                    if ValueToken.IsValue() then
                        if not ValueToken.AsValue().IsNull() then
                            Line += ValueToken.AsValue().AsText();
            end else
                if ErrorToken.IsValue() then
                    Line := ErrorToken.AsValue().AsText();
            if Line <> '' then begin
                if Result <> '' then
                    Result += '; ';
                Result += Line;
            end;
        end;
        exit(Result);
    end;

    var
        EInvoiceAPI: Codeunit "I2I E-Invoice API Client";
}
