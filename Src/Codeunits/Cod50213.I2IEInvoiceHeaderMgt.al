codeunit 50213 "I2I E-Invoice Header Mgt."
{
    Permissions = tabledata "Sales Invoice Header" = RM, tabledata "Sales Cr.Memo Header" = RM,
                  tabledata "I2I E-Invoice Header" = RIMD, tabledata "I2I E-Invoice Line" = RIMD,
                  tabledata "I2I E-Invoice Error" = RIMD;

    var
        Helper: Codeunit "I2I E-Inv. Data Helper";
        CannotRevalidateErr: Label '%1 %2 has status %3 and cannot be revalidated.', Comment = '%1 = document type, %2 = no., %3 = status';
        RevalidateOkMsg: Label '%1 %2 passed all checks and is Open for sending.', Comment = '%1 = document type, %2 = no.';
        RevalidateErrorsMsg: Label '%1 %2 could not be built. Open the E-Invoice to see the errors.', Comment = '%1 = document type, %2 = no.';
        SendRejectedQst: Label '%1 %2: E-Invoice status is now %3. Complyance returned %4 error(s). Each error is listed on the E-Invoice, linked to its line, and the full response is in Log Entries.\\Do you want to open the E-Invoice now?', Comment = '%1 = document type, %2 = no., %3 = status, %4 = number of errors';
        StatusMsg: Label '%1 %2\\Complyance state: %3\Government status: %4\FTA approval: %5\Peppol status: %6', Comment = '%1 = document type, %2 = no., %3 = state, %4 = government status, %5 = FTA approval, %6 = Peppol status';
        StatusFailedMsg: Label '%1 %2\\Complyance state: %3\\What is wrong: %4\\The errors are listed on the E-Invoice and the full response is in Log Entries.', Comment = '%1 = document type, %2 = no., %3 = state, %4 = failure reason';
        StepFailedTxt: Label 'Validation step "%1" failed: %2', Comment = '%1 = step name, %2 = error';
        GovernmentSummaryTxt: Label ' | Government: %1 (%2)', Comment = '%1 = government status, %2 = stage and response code';
        ResponseCodeTxt: Label ', response %1', Comment = '%1 = AP / AB / RE';
        FTASummaryTxt: Label ' | FTA: %1', Comment = '%1 = FTA status';
        ProblemSummaryTxt: Label ' | Problem: %1', Comment = '%1 = failure reason';
        GovernmentRejectedTxt: Label 'The tax authority rejected the e-invoice (response code RE, stage %1).', Comment = '%1 = internal status';
        GovernmentStatusTxt: Label 'The tax authority status is %1 (stage %2).', Comment = '%1 = status, %2 = internal status';
        SendStatusMsg: Label '%1 %2: E-Invoice status is now %3.', Comment = '%1 = document type, %2 = no., %3 = status';
        SendResultMsg: Label '%1 %2: E-Invoice status is now %3.\\%4\\Use Log Entries for the full request and response.', Comment = '%1 = document type, %2 = no., %3 = status, %4 = log message';
        NoDocumentIdMsg: Label '%1 %2 has no Complyance document ID to check.', Comment = '%1 = document type, %2 = no.';

    procedure Revalidate(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]; ShowResult: Boolean): Boolean
    var
        CurrentStatus: Enum "I2I E-Invoice Status";
        IsValid: Boolean;
    begin
        Helper.TestDocumentInScope(DocumentType, DocumentNo);
        CurrentStatus := GetPostedStatus(DocumentType, DocumentNo);
        if CurrentStatus in [CurrentStatus::"In Progress", CurrentStatus::Processed] then
            Error(CannotRevalidateErr, DocumentType, DocumentNo, CurrentStatus);

        IsValid := RefreshSnapshot(DocumentType, DocumentNo);
        if IsValid then
            SetPostedStatus(DocumentType, DocumentNo, CurrentStatus::Open)
        else
            SetPostedStatus(DocumentType, DocumentNo, CurrentStatus::"Validation Error");
        Commit();

        if ShowResult then
            ShowValidationSummary(DocumentType, DocumentNo, IsValid);
        exit(IsValid);
    end;

    local procedure ShowValidationSummary(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]; IsValid: Boolean)
    var
        ErrorDisplay: Codeunit "I2I E-Inv. Error Display";
    begin
        if ErrorDisplay.CheckPostedDocument(DocumentType, DocumentNo) then begin
            if IsValid then
                Message(RevalidateOkMsg, DocumentType, DocumentNo);
            if not IsValid then
                Message(RevalidateErrorsMsg, DocumentType, DocumentNo);
        end;
    end;

    procedure RefreshSnapshot(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]): Boolean
    var
        EInvoiceHeader: Record "I2I E-Invoice Header";
        Validator: Codeunit "I2I E-Invoice Validator";
        Builder: Codeunit "I2I E-Inv. JSON Builder";
        Errors: List of [Text];
        ErrorLineNos: List of [Integer];
        SourceLineNos: List of [Integer];
        JSONText: Text;
        Index: Integer;
        BCLineNo: Integer;
    begin
        GetOrCreateHeader(DocumentType, DocumentNo, EInvoiceHeader);
        FillFromPostedDocument(EInvoiceHeader);

        case DocumentType of
            DocumentType::Invoice:
                Validator.ValidateInvoice(DocumentNo, Errors);
            DocumentType::"Credit Memo":
                Validator.ValidateCreditMemo(DocumentNo, Errors);
        end;
        Validator.GetErrorLineNos(ErrorLineNos);

        DeleteLinesAndErrors(EInvoiceHeader, true);
        if TryBuildPayload(Builder, DocumentType, DocumentNo, JSONText) then begin
            Builder.GetSourceLineNos(SourceLineNos);
            FillFromPayload(EInvoiceHeader, JSONText, SourceLineNos);
        end else
            Errors.Add(GetLastErrorText());

        for Index := 1 to Errors.Count() do begin
            BCLineNo := 0;
            if Index <= ErrorLineNos.Count() then
                BCLineNo := ErrorLineNos.Get(Index);
            InsertError(EInvoiceHeader, FindLineBySourceLineNo(EInvoiceHeader."Entry No.", BCLineNo),
                Enum::"I2I E-Inv. Error Source"::"BC Check", '', '', Errors.Get(Index));
        end;
        UpdateLineStatuses(EInvoiceHeader."Entry No.");

        EInvoiceHeader.Get(EInvoiceHeader."Entry No.");
        EInvoiceHeader."Last Validated At" := CurrentDateTime();
        EInvoiceHeader."Last Validated By" := CopyStr(UserId(), 1, MaxStrLen(EInvoiceHeader."Last Validated By"));
        EInvoiceHeader.Modify();
        exit(Errors.Count() = 0);
    end;

    [TryFunction]
    local procedure TryBuildPayload(var Builder: Codeunit "I2I E-Inv. JSON Builder"; DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]; var JSONText: Text)
    begin
        JSONText := Builder.BuildUnchecked(DocumentNo, DocumentType);
    end;

    procedure RecordSubmission(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]; RequestPayload: Text; ResponsePayload: Text; HTTPStatusCode: Integer; DocumentId: Text; MessageText: Text; IsExistingDocument: Boolean)
    var
        EInvoiceHeader: Record "I2I E-Invoice Header";
        Setup: Record "I2I E-Invoice Setup";
    begin
        GetOrCreateHeader(DocumentType, DocumentNo, EInvoiceHeader);
        if Setup.Get() then begin
            EInvoiceHeader.Environment := CopyStr(Helper.GetEnvironmentText(Setup), 1, MaxStrLen(EInvoiceHeader.Environment));
            EInvoiceHeader.Purpose := CopyStr(Helper.GetPurposeText(Setup), 1, MaxStrLen(EInvoiceHeader.Purpose));
            EInvoiceHeader.Source := CopyStr(Helper.GetSourceText(Setup), 1, MaxStrLen(EInvoiceHeader.Source));
        end;
        EInvoiceHeader."Attempt Count" += 1;
        if EInvoiceHeader."First Sent At" = 0DT then
            EInvoiceHeader."First Sent At" := CurrentDateTime();
        EInvoiceHeader."Last Sent At" := CurrentDateTime();
        EInvoiceHeader."Last HTTP Status" := HTTPStatusCode;
        EInvoiceHeader."Last Message" := CopyStr(MessageText, 1, MaxStrLen(EInvoiceHeader."Last Message"));
        if DocumentId <> '' then
            EInvoiceHeader."Complyance Document ID" := CopyStr(DocumentId, 1, MaxStrLen(EInvoiceHeader."Complyance Document ID"));
        EInvoiceHeader."Final State" := '';
        EInvoiceHeader."Completed At" := 0DT;
        EInvoiceHeader.SetBlobText(EInvoiceHeader.FieldNo("Request JSON"), RequestPayload);
        EInvoiceHeader.SetBlobText(EInvoiceHeader.FieldNo("Response JSON"), ResponsePayload);
        EInvoiceHeader.Modify();

        DeleteComplyanceErrors(EInvoiceHeader."Entry No.");
        if not IsExistingDocument then
            InsertComplyanceErrors(EInvoiceHeader, ResponsePayload);
        UpdateLineStatuses(EInvoiceHeader."Entry No.");
    end;

    procedure RecordFinalState(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]; State: Text; ResponsePayload: Text; MessageText: Text)
    var
        EInvoiceHeader: Record "I2I E-Invoice Header";
    begin
        GetOrCreateHeader(DocumentType, DocumentNo, EInvoiceHeader);
        EInvoiceHeader."Final State" := CopyStr(State, 1, MaxStrLen(EInvoiceHeader."Final State"));
        EInvoiceHeader."Completed At" := CurrentDateTime();
        EInvoiceHeader."Last HTTP Status" := 200;
        EInvoiceHeader."Last Message" := CopyStr(MessageText, 1, MaxStrLen(EInvoiceHeader."Last Message"));
        EInvoiceHeader.SetBlobText(EInvoiceHeader.FieldNo("Response JSON"), ResponsePayload);
        EInvoiceHeader.Modify();

        DeleteComplyanceErrors(EInvoiceHeader."Entry No.");
        InsertComplyanceErrors(EInvoiceHeader, ResponsePayload);
        UpdateLineStatuses(EInvoiceHeader."Entry No.");
    end;

    procedure RecordTechnicalError(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]; HTTPStatusCode: Integer; MessageText: Text)
    var
        EInvoiceHeader: Record "I2I E-Invoice Header";
    begin
        GetOrCreateHeader(DocumentType, DocumentNo, EInvoiceHeader);
        EInvoiceHeader."Last HTTP Status" := HTTPStatusCode;
        EInvoiceHeader."Last Message" := CopyStr(MessageText, 1, MaxStrLen(EInvoiceHeader."Last Message"));
        EInvoiceHeader.Modify();
    end;

    procedure RecoverDocumentId(var EInvoiceHeader: Record "I2I E-Invoice Header"): Text
    var
        ResponseJSON: JsonObject;
        DataToken: JsonToken;
        DataJSON: JsonObject;
        DocumentId: Text;
        SuccessToken: JsonToken;
    begin
        if EInvoiceHeader."Complyance Document ID" <> '' then
            exit(EInvoiceHeader."Complyance Document ID");
        if not ResponseJSON.ReadFrom(EInvoiceHeader.GetBlobText(EInvoiceHeader.FieldNo("Response JSON"))) then
            exit('');

        if ResponseJSON.Get('success', SuccessToken) then
            if SuccessToken.IsObject() then
                ResponseJSON := SuccessToken.AsObject();
        if ResponseJSON.Get('data', DataToken) then
            if DataToken.IsObject() then
                ResponseJSON := DataToken.AsObject();
        DocumentId := Txt(ResponseJSON, 'documentId');
        if DocumentId = '' then
            if ResponseJSON.Get('data', DataToken) then
                if DataToken.IsObject() then begin
                    DataJSON := DataToken.AsObject();
                    DocumentId := Txt(DataJSON, 'documentId');
                end;
        if DocumentId = '' then
            exit('');

        EInvoiceHeader."Complyance Document ID" := CopyStr(DocumentId, 1, MaxStrLen(EInvoiceHeader."Complyance Document ID"));
        EInvoiceHeader.Modify();
        exit(EInvoiceHeader."Complyance Document ID");
    end;

    procedure SendNow(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20])
    var
        Sender: Codeunit "I2I E-Invoice Sender";
    begin
        if not Revalidate(DocumentType, DocumentNo, false) then begin
            ShowValidationSummary(DocumentType, DocumentNo, false);
            exit;
        end;
        Sender.SendDocument(DocumentType, DocumentNo);
        ShowSendResult(DocumentType, DocumentNo);
    end;

    local procedure ShowSendResult(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20])
    var
        LogEntry: Record "I2I E-Invoice Log Entry";
        EInvoiceHeader: Record "I2I E-Invoice Header";
        Status: Enum "I2I E-Invoice Status";
        ErrorCount: Integer;
    begin
        if not GuiAllowed() then
            exit;
        Status := GetPostedStatus(DocumentType, DocumentNo);
        if FindHeader(DocumentType, DocumentNo, EInvoiceHeader) then begin
            EInvoiceHeader.CalcFields("No. of Errors");
            ErrorCount := EInvoiceHeader."No. of Errors";
        end;

        if ErrorCount > 0 then begin
            if Confirm(SendRejectedQst, true, DocumentType, DocumentNo, Status, ErrorCount) then
                OpenEInvoice(DocumentType, DocumentNo);
            exit;
        end;

        LogEntry.SetRange("I2I Document Type", DocumentType);
        LogEntry.SetRange("I2I Document No.", DocumentNo);
        if LogEntry.FindLast() then
            Message(SendResultMsg, DocumentType, DocumentNo, Status, LogEntry."I2I Message")
        else
            Message(SendStatusMsg, DocumentType, DocumentNo, Status);
    end;

    procedure CheckStatusNow(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20])
    var
        ReportJob: Codeunit "I2I E-Invoice Report Job";
        EInvoiceHeader: Record "I2I E-Invoice Header";
    begin
        if not ReportJob.CheckDocument(DocumentType, DocumentNo) then begin
            Message(NoDocumentIdMsg, DocumentType, DocumentNo);
            exit;
        end;
        if not GuiAllowed() then
            exit;
        if not FindHeader(DocumentType, DocumentNo, EInvoiceHeader) then
            exit;
        if EInvoiceHeader."Failure Reason" <> '' then
            Message(StatusFailedMsg, DocumentType, DocumentNo, EInvoiceHeader."Complyance State", EInvoiceHeader."Failure Reason")
        else
            Message(StatusMsg, DocumentType, DocumentNo, EInvoiceHeader."Complyance State", EInvoiceHeader."Government Status",
                EInvoiceHeader."FTA Approval", EInvoiceHeader."Peppol Status");
    end;

    procedure RecordStatusCheck(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]; ResponsePayload: Text)
    var
        EInvoiceHeader: Record "I2I E-Invoice Header";
        Root: JsonObject;
        Data: JsonObject;
        Token: JsonToken;
        StatusAt: DateTime;
    begin
        if not Root.ReadFrom(ResponsePayload) then
            exit;
        Data := Root;
        if Root.Get('success', Token) then
            if Token.IsObject() then
                Data := Token.AsObject();
        if Data.Get('data', Token) then
            if Token.IsObject() then
                Data := Token.AsObject();

        GetOrCreateHeader(DocumentType, DocumentNo, EInvoiceHeader);
        if EInvoiceHeader."Complyance Document ID" = '' then
            EInvoiceHeader."Complyance Document ID" := CopyStr(Txt(Data, 'documentId'), 1, MaxStrLen(EInvoiceHeader."Complyance Document ID"));
        EInvoiceHeader."Last Status Check At" := CurrentDateTime();
        EInvoiceHeader."Complyance State" := CopyStr(GetComplyanceState(Data), 1, MaxStrLen(EInvoiceHeader."Complyance State"));
        EInvoiceHeader."Government Status" := CopyStr(Txt(Data, 'government.currentStatus.userFacingStatus'), 1, MaxStrLen(EInvoiceHeader."Government Status"));
        EInvoiceHeader."Government Internal Status" := CopyStr(Txt(Data, 'government.currentStatus.internalStatus'), 1, MaxStrLen(EInvoiceHeader."Government Internal Status"));
        EInvoiceHeader."Peppol Status" := CopyStr(Txt(Data, 'government.currentStatus.peppolDocumentStatus'), 1, MaxStrLen(EInvoiceHeader."Peppol Status"));
        EInvoiceHeader."Government Response Code" := CopyStr(Txt(Data, 'government.currentStatus.details.responseCode'), 1, MaxStrLen(EInvoiceHeader."Government Response Code"));
        Clear(StatusAt);
        if Evaluate(StatusAt, Txt(Data, 'government.currentStatus.occurredAtUtc'), 9) then;
        EInvoiceHeader."Government Status At" := StatusAt;
        EInvoiceHeader."FTA Approval" := CopyStr(Txt(Data, 'compliance.ftaApprovedStatus'), 1, MaxStrLen(EInvoiceHeader."FTA Approval"));
        EInvoiceHeader."Compliance UUID" := CopyStr(Txt(Data, 'compliance.uuid'), 1, MaxStrLen(EInvoiceHeader."Compliance UUID"));
        EInvoiceHeader."Validation Result" := CopyStr(Txt(Data, 'validationResults.status'), 1, MaxStrLen(EInvoiceHeader."Validation Result"));
        EInvoiceHeader."Failure Reason" := CopyStr(BuildFailureReason(Data), 1, MaxStrLen(EInvoiceHeader."Failure Reason"));
        EInvoiceHeader."FTA Status" := GetFTAStatus(Data);
        EInvoiceHeader.SetBlobText(EInvoiceHeader.FieldNo("Response JSON"), ResponsePayload);
        EInvoiceHeader.Modify();
        SetPostedFTAStatus(DocumentType, DocumentNo, EInvoiceHeader."FTA Status");

        if not HasErrorList(Data) then
            InsertFailedValidationSteps(EInvoiceHeader, Data);
    end;

    procedure GetComplyanceState(Data: JsonObject): Text
    var
        Token: JsonToken;
        State: Text;
        ValidationResult: Text;
    begin
        State := Txt(Data, 'state');
        if State <> '' then
            exit(State);
        if Data.Get('statuses', Token) then begin
            State := FindState(Token);
            if State <> '' then
                exit(State);
        end;

        if not Data.Get('isTerminal', Token) then
            exit('');
        if not Token.IsValue() then
            exit('');
        if Token.AsValue().IsNull() then
            exit('');
        if not Token.AsValue().AsBoolean() then
            exit('processing');
        ValidationResult := LowerCase(Txt(Data, 'validationResults.status'));
        if ValidationResult = '' then
            ValidationResult := LowerCase(Txt(Data, 'government.currentStatus.userFacingStatus'));
        case ValidationResult of
            'valid':
                exit('final_valid');
            '':
                exit('');
        end;
        exit('final_invalid');
    end;

    local procedure FindState(StatusesToken: JsonToken): Text
    var
        Statuses: JsonArray;
        Item: JsonToken;
        Source: JsonObject;
        FieldName: Text;
        Value: Text;
    begin
        if StatusesToken.IsArray() then begin
            Statuses := StatusesToken.AsArray();
            if Statuses.Count() = 0 then
                exit('');
            Statuses.Get(Statuses.Count() - 1, Item);
            if not Item.IsObject() then
                exit('');
            Source := Item.AsObject();
        end else begin
            if not StatusesToken.IsObject() then
                exit('');
            Source := StatusesToken.AsObject();
        end;
        foreach FieldName in StateFieldNames() do begin
            Value := Txt(Source, FieldName);
            if Value <> '' then
                exit(Value);
        end;
        exit('');
    end;

    local procedure StateFieldNames() Names: List of [Text]
    begin
        Names.Add('state');
        Names.Add('currentState');
        Names.Add('current');
        Names.Add('processingState');
        Names.Add('status');
    end;

    procedure GetGovernmentSummary(ResponsePayload: Text): Text
    var
        Root: JsonObject;
        Data: JsonObject;
        Token: JsonToken;
        Summary: Text;
        Details: Text;
        Reason: Text;
        FTAStatus: Enum "I2I FTA Status";
    begin
        if not Root.ReadFrom(ResponsePayload) then
            exit('');
        Data := Root;
        if Root.Get('success', Token) then
            if Token.IsObject() then
                Data := Token.AsObject();
        if Data.Get('data', Token) then
            if Token.IsObject() then
                Data := Token.AsObject();

        Details := Txt(Data, 'government.currentStatus.internalStatus');
        if Txt(Data, 'government.currentStatus.details.responseCode') <> '' then
            Details += StrSubstNo(ResponseCodeTxt, Txt(Data, 'government.currentStatus.details.responseCode'));
        if Txt(Data, 'government.currentStatus.userFacingStatus') <> '' then
            Summary := StrSubstNo(GovernmentSummaryTxt, Txt(Data, 'government.currentStatus.userFacingStatus'), Details);

        FTAStatus := GetFTAStatus(Data);
        if FTAStatus <> FTAStatus::" " then begin
            Summary += StrSubstNo(FTASummaryTxt, FTAStatus);
            if Txt(Data, 'compliance.ftaApprovedStatus') <> '' then
                Summary += ' (' + Txt(Data, 'compliance.ftaApprovedStatus') + ')';
        end;

        Reason := BuildFailureReason(Data);
        if Reason <> '' then
            Summary += StrSubstNo(ProblemSummaryTxt, Reason);
        exit(Summary);
    end;

    procedure RecordUnreadableStatus(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]; ResponsePayload: Text; Reason: Text)
    var
        EInvoiceHeader: Record "I2I E-Invoice Header";
    begin
        GetOrCreateHeader(DocumentType, DocumentNo, EInvoiceHeader);
        EInvoiceHeader."Last Status Check At" := CurrentDateTime();
        EInvoiceHeader."Last Message" := CopyStr(Reason, 1, MaxStrLen(EInvoiceHeader."Last Message"));
        EInvoiceHeader.SetBlobText(EInvoiceHeader.FieldNo("Response JSON"), ResponsePayload);
        EInvoiceHeader.Modify();
    end;

    local procedure GetFTAStatus(Data: JsonObject): Enum "I2I FTA Status"
    var
        ResponseCode: Text;
        Approval: Text;
        Stage: Text;
        PeppolStatus: Text;
    begin
        ResponseCode := UpperCase(Txt(Data, 'government.currentStatus.details.responseCode'));
        if ResponseCode = '' then
            ResponseCode := UpperCase(Txt(Data, 'government.tddMLS.responseCode'));
        Approval := UpperCase(Txt(Data, 'compliance.ftaApprovedStatus'));
        Stage := UpperCase(Txt(Data, 'government.currentStatus.internalStatus'));
        PeppolStatus := UpperCase(Txt(Data, 'government.currentStatus.peppolDocumentStatus'));

        if (ResponseCode = 'RE') or (Approval = 'REJECTED') or Stage.Contains('REJECTED') then
            exit("I2I FTA Status"::Rejected);
        if (ResponseCode = 'AP') or (Approval = 'APPROVED') or (Stage = 'ACCEPTED_BY_C5') then
            exit("I2I FTA Status"::Accepted);
        if ResponseCode = 'AB' then
            exit("I2I FTA Status"::Acknowledged);
        if Stage.Contains('C5') or (PeppolStatus in ['SUBMITTED', 'PROCESSING']) then
            exit("I2I FTA Status"::Submitted);
        exit("I2I FTA Status"::" ");
    end;

    procedure GetFTAStatusStyle(FTAStatus: Enum "I2I FTA Status"): Text
    begin
        case FTAStatus of
            FTAStatus::Accepted:
                exit('Favorable');
            FTAStatus::Rejected:
                exit('Unfavorable');
            FTAStatus::Submitted, FTAStatus::Acknowledged:
                exit('Ambiguous');
        end;
        exit('Standard');
    end;

    // Colour for the ASP Status: green when accepted, red when it failed, yellow while it is still open or in progress.
    procedure GetASPStatusStyle(ASPStatus: Enum "I2I E-Invoice Status"): Text
    begin
        case ASPStatus of
            ASPStatus::Processed:
                exit('Favorable');
            ASPStatus::Failed, ASPStatus::Rejected, ASPStatus::"Validation Error", ASPStatus::Error:
                exit('Unfavorable');
            ASPStatus::"In Progress", ASPStatus::Open:
                exit('Ambiguous');
        end;
        exit('Standard');
    end;

    local procedure BuildFailureReason(Data: JsonObject): Text
    var
        Token: JsonToken;
        ItemToken: JsonToken;
        Item: JsonObject;
        Reason: Text;
        ResponseCode: Text;
        Line: Text;
    begin
        if Data.SelectToken('errors', Token) then
            if Token.IsArray() then
                foreach ItemToken in Token.AsArray() do
                    if ItemToken.IsObject() then begin
                        Item := ItemToken.AsObject();
                        Line := Txt(Item, 'message');
                        if Txt(Item, 'code') <> '' then
                            Line := Txt(Item, 'code') + ': ' + Line;
                        if Txt(Item, 'getsPath') <> '' then
                            Line := Line + ' (' + Txt(Item, 'getsPath') + ')';
                        AppendReason(Reason, Line);
                    end else
                        if ItemToken.IsValue() then
                            AppendReason(Reason, ItemToken.AsValue().AsText());

        if Data.SelectToken('validationResults.validationSteps', Token) then
            if Token.IsArray() then
                foreach ItemToken in Token.AsArray() do
                    if ItemToken.IsObject() then begin
                        Item := ItemToken.AsObject();
                        if (LowerCase(Txt(Item, 'status')) <> 'valid') and (Txt(Item, 'error') <> '') then
                            AppendReason(Reason, StrSubstNo(StepFailedTxt, Txt(Item, 'name'), Txt(Item, 'error')));
                    end;

        ResponseCode := UpperCase(Txt(Data, 'government.currentStatus.details.responseCode'));
        if ResponseCode = 'RE' then
            AppendReason(Reason, StrSubstNo(GovernmentRejectedTxt, Txt(Data, 'government.currentStatus.internalStatus')));
        if UpperCase(Txt(Data, 'government.currentStatus.userFacingStatus')) in ['INVALID', 'REJECTED', 'FAILED'] then
            if ResponseCode <> 'RE' then
                AppendReason(Reason, StrSubstNo(GovernmentStatusTxt, Txt(Data, 'government.currentStatus.userFacingStatus'), Txt(Data, 'government.currentStatus.internalStatus')));
        exit(Reason);
    end;

    local procedure AppendReason(var Reason: Text; Line: Text)
    begin
        if Line = '' then
            exit;
        if Reason <> '' then
            Reason += '; ';
        Reason += Line;
    end;

    local procedure HasErrorList(Data: JsonObject): Boolean
    var
        Token: JsonToken;
    begin
        if not Data.SelectToken('errors', Token) then
            exit(false);
        if not Token.IsArray() then
            exit(false);
        exit(Token.AsArray().Count() > 0);
    end;

    local procedure InsertFailedValidationSteps(EInvoiceHeader: Record "I2I E-Invoice Header"; Data: JsonObject)
    var
        Token: JsonToken;
        ItemToken: JsonToken;
        Item: JsonObject;
    begin
        if not Data.SelectToken('validationResults.validationSteps', Token) then
            exit;
        if not Token.IsArray() then
            exit;
        foreach ItemToken in Token.AsArray() do
            if ItemToken.IsObject() then begin
                Item := ItemToken.AsObject();
                if (LowerCase(Txt(Item, 'status')) <> 'valid') and (Txt(Item, 'error') <> '') then
                    InsertError(EInvoiceHeader, 0, Enum::"I2I E-Inv. Error Source"::Complyance, 'validationResults', Txt(Item, 'name'), Txt(Item, 'error'));
            end;
    end;

    procedure ResetToOpen(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20])
    var
        LogMgt: Codeunit "I2I E-Invoice Log Mgt.";
        EInvoiceHeader: Record "I2I E-Invoice Header";
        CurrentStatus: Enum "I2I E-Invoice Status";
    begin
        Helper.TestDocumentInScope(DocumentType, DocumentNo);
        CurrentStatus := GetPostedStatus(DocumentType, DocumentNo);
        if not (CurrentStatus in [CurrentStatus::Error, CurrentStatus::Failed, CurrentStatus::Validated,
                                  CurrentStatus::Rejected, CurrentStatus::"Validation Error"]) then
            exit;
        LogMgt.ResetDocumentForRetry(DocumentType, DocumentNo);
        SetPostedStatus(DocumentType, DocumentNo, CurrentStatus::Open);
        SetPostedFTAStatus(DocumentType, DocumentNo, "I2I FTA Status"::" ");
        if FindHeader(DocumentType, DocumentNo, EInvoiceHeader) then begin
            EInvoiceHeader."FTA Status" := "I2I FTA Status"::" ";
            EInvoiceHeader.Modify();
        end;
        Commit();
    end;

    procedure OpenEInvoice(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20])
    var
        EInvoiceHeader: Record "I2I E-Invoice Header";
    begin
        if not FindHeader(DocumentType, DocumentNo, EInvoiceHeader) then begin
            RefreshSnapshot(DocumentType, DocumentNo);
            Commit();
            FindHeader(DocumentType, DocumentNo, EInvoiceHeader);
        end;
        Page.Run(Page::"I2I E-Invoice Document", EInvoiceHeader);
    end;

    procedure OpenPostedDocument(EInvoiceHeader: Record "I2I E-Invoice Header")
    var
        SalesInvoiceHeader: Record "Sales Invoice Header";
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
    begin
        case EInvoiceHeader."Document Type" of
            EInvoiceHeader."Document Type"::Invoice:
                if SalesInvoiceHeader.Get(EInvoiceHeader."Document No.") then
                    Page.Run(Page::"Posted Sales Invoice", SalesInvoiceHeader);
            EInvoiceHeader."Document Type"::"Credit Memo":
                if SalesCrMemoHeader.Get(EInvoiceHeader."Document No.") then
                    Page.Run(Page::"Posted Sales Credit Memo", SalesCrMemoHeader);
        end;
    end;

    [EventSubscriber(ObjectType::Table, Database::"Sales Invoice Header", 'OnAfterModifyEvent', '', false, false)]
    local procedure MirrorInvoiceStatus(var Rec: Record "Sales Invoice Header"; var xRec: Record "Sales Invoice Header"; RunTrigger: Boolean)
    begin
        if Rec.IsTemporary() then
            exit;
        SyncStatus(Enum::"Sales Document Type"::Invoice, Rec."No.", Rec."I2I E-Invoice Status");
    end;

    [EventSubscriber(ObjectType::Table, Database::"Sales Cr.Memo Header", 'OnAfterModifyEvent', '', false, false)]
    local procedure MirrorCreditMemoStatus(var Rec: Record "Sales Cr.Memo Header"; var xRec: Record "Sales Cr.Memo Header"; RunTrigger: Boolean)
    begin
        if Rec.IsTemporary() then
            exit;
        SyncStatus(Enum::"Sales Document Type"::"Credit Memo", Rec."No.", Rec."I2I E-Invoice Status");
    end;

    local procedure SyncStatus(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]; NewStatus: Enum "I2I E-Invoice Status")
    var
        EInvoiceHeader: Record "I2I E-Invoice Header";
    begin
        if not FindHeader(DocumentType, DocumentNo, EInvoiceHeader) then begin
            if NewStatus = NewStatus::" " then
                exit;
            GetOrCreateHeader(DocumentType, DocumentNo, EInvoiceHeader);
            FillFromPostedDocument(EInvoiceHeader);
            EInvoiceHeader.Get(EInvoiceHeader."Entry No.");
        end;
        if EInvoiceHeader.Status = NewStatus then
            exit;
        EInvoiceHeader.Status := NewStatus;
        EInvoiceHeader.Modify();
    end;

    procedure GetPostedStatus(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]): Enum "I2I E-Invoice Status"
    var
        SalesInvoiceHeader: Record "Sales Invoice Header";
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
    begin
        case DocumentType of
            DocumentType::Invoice:
                if SalesInvoiceHeader.Get(DocumentNo) then
                    exit(SalesInvoiceHeader."I2I E-Invoice Status");
            DocumentType::"Credit Memo":
                if SalesCrMemoHeader.Get(DocumentNo) then
                    exit(SalesCrMemoHeader."I2I E-Invoice Status");
        end;
        exit(Enum::"I2I E-Invoice Status"::" ");
    end;

    procedure SetPostedStatus(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]; NewStatus: Enum "I2I E-Invoice Status")
    var
        SalesInvoiceHeader: Record "Sales Invoice Header";
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
    begin
        case DocumentType of
            DocumentType::Invoice:
                if SalesInvoiceHeader.Get(DocumentNo) then begin
                    SalesInvoiceHeader."I2I E-Invoice Status" := NewStatus;
                    SalesInvoiceHeader.Modify();
                end;
            DocumentType::"Credit Memo":
                if SalesCrMemoHeader.Get(DocumentNo) then begin
                    SalesCrMemoHeader."I2I E-Invoice Status" := NewStatus;
                    SalesCrMemoHeader.Modify();
                end;
        end;
    end;

    procedure SetPostedFTAStatus(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]; NewFTAStatus: Enum "I2I FTA Status")
    var
        SalesInvoiceHeader: Record "Sales Invoice Header";
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
    begin
        case DocumentType of
            DocumentType::Invoice:
                if SalesInvoiceHeader.Get(DocumentNo) then begin
                    SalesInvoiceHeader."I2I FTA Status" := NewFTAStatus;
                    SalesInvoiceHeader.Modify();
                end;
            DocumentType::"Credit Memo":
                if SalesCrMemoHeader.Get(DocumentNo) then begin
                    SalesCrMemoHeader."I2I FTA Status" := NewFTAStatus;
                    SalesCrMemoHeader.Modify();
                end;
        end;
    end;

    procedure GetErrorSummary(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]): Text
    var
        EInvoiceHeader: Record "I2I E-Invoice Header";
        EInvoiceError: Record "I2I E-Invoice Error";
        Summary: Text;
    begin
        if not FindHeader(DocumentType, DocumentNo, EInvoiceHeader) then
            exit('');
        EInvoiceError.SetRange("Entry No.", EInvoiceHeader."Entry No.");
        EInvoiceError.SetRange(Severity, EInvoiceError.Severity::Error);
        if EInvoiceError.FindSet() then
            repeat
                if Summary <> '' then
                    Summary += '; ';
                if EInvoiceError."Line No." <> 0 then
                    Summary += StrSubstNo('Line %1: ', EInvoiceError."Line No.");
                Summary += EInvoiceError.Message;
            until EInvoiceError.Next() = 0;
        exit(Summary);
    end;

    procedure FindHeader(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]; var EInvoiceHeader: Record "I2I E-Invoice Header"): Boolean
    begin
        EInvoiceHeader.Reset();
        EInvoiceHeader.SetCurrentKey("Document Type", "Document No.");
        EInvoiceHeader.SetRange("Document Type", DocumentType);
        EInvoiceHeader.SetRange("Document No.", DocumentNo);
        exit(EInvoiceHeader.FindFirst());
    end;

    local procedure GetOrCreateHeader(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]; var EInvoiceHeader: Record "I2I E-Invoice Header")
    begin
        if FindHeader(DocumentType, DocumentNo, EInvoiceHeader) then begin
            EInvoiceHeader.Reset();
            exit;
        end;
        EInvoiceHeader.Reset();
        EInvoiceHeader.Init();
        EInvoiceHeader."Entry No." := 0;
        EInvoiceHeader."Document Type" := DocumentType;
        EInvoiceHeader."Document No." := DocumentNo;
        EInvoiceHeader.Status := GetPostedStatus(DocumentType, DocumentNo);
        EInvoiceHeader.Insert();
    end;

    local procedure FillFromPostedDocument(var EInvoiceHeader: Record "I2I E-Invoice Header")
    var
        SalesInvoiceHeader: Record "Sales Invoice Header";
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
    begin
        EInvoiceHeader.Get(EInvoiceHeader."Entry No.");
        case EInvoiceHeader."Document Type" of
            EInvoiceHeader."Document Type"::Invoice:
                if SalesInvoiceHeader.Get(EInvoiceHeader."Document No.") then begin
                    SalesInvoiceHeader.CalcFields(Amount, "Amount Including VAT");
                    EInvoiceHeader."Posting Date" := SalesInvoiceHeader."Posting Date";
                    EInvoiceHeader."Customer No." := SalesInvoiceHeader."Bill-to Customer No.";
                    EInvoiceHeader."Buyer Name" := CopyStr(SalesInvoiceHeader."Bill-to Name", 1, MaxStrLen(EInvoiceHeader."Buyer Name"));
                    EInvoiceHeader."Currency Code" := Helper.GetDocumentCurrencyISO(SalesInvoiceHeader."Currency Code");
                    EInvoiceHeader."Due Date" := SalesInvoiceHeader."Due Date";
                    EInvoiceHeader."Total Taxable Amount" := SalesInvoiceHeader.Amount;
                    EInvoiceHeader."Total VAT Amount" := SalesInvoiceHeader."Amount Including VAT" - SalesInvoiceHeader.Amount;
                    EInvoiceHeader."Total Incl. VAT" := SalesInvoiceHeader."Amount Including VAT";
                    EInvoiceHeader.Status := SalesInvoiceHeader."I2I E-Invoice Status";
                end;
            EInvoiceHeader."Document Type"::"Credit Memo":
                if SalesCrMemoHeader.Get(EInvoiceHeader."Document No.") then begin
                    SalesCrMemoHeader.CalcFields(Amount, "Amount Including VAT");
                    EInvoiceHeader."Posting Date" := SalesCrMemoHeader."Posting Date";
                    EInvoiceHeader."Customer No." := SalesCrMemoHeader."Bill-to Customer No.";
                    EInvoiceHeader."Buyer Name" := CopyStr(SalesCrMemoHeader."Bill-to Name", 1, MaxStrLen(EInvoiceHeader."Buyer Name"));
                    EInvoiceHeader."Currency Code" := Helper.GetDocumentCurrencyISO(SalesCrMemoHeader."Currency Code");
                    EInvoiceHeader."Original Invoice No." := SalesCrMemoHeader."Applies-to Doc. No.";
                    EInvoiceHeader."Total Taxable Amount" := SalesCrMemoHeader.Amount;
                    EInvoiceHeader."Total VAT Amount" := SalesCrMemoHeader."Amount Including VAT" - SalesCrMemoHeader.Amount;
                    EInvoiceHeader."Total Incl. VAT" := SalesCrMemoHeader."Amount Including VAT";
                    EInvoiceHeader.Status := SalesCrMemoHeader."I2I E-Invoice Status";
                end;
        end;
        EInvoiceHeader.Modify();
    end;

    local procedure FillFromPayload(var EInvoiceHeader: Record "I2I E-Invoice Header"; JSONText: Text; SourceLineNos: List of [Integer])
    var
        Envelope: JsonObject;
        Payload: JsonObject;
        Token: JsonToken;
        LineToken: JsonToken;
        Lines: JsonArray;
        LineIndex: Integer;
    begin
        if not Envelope.ReadFrom(JSONText) then
            exit;
        if not Envelope.Get('payload', Token) then
            exit;
        Payload := Token.AsObject();

        EInvoiceHeader.Get(EInvoiceHeader."Entry No.");
        EInvoiceHeader.Environment := CopyStr(Txt(Envelope, 'environment'), 1, MaxStrLen(EInvoiceHeader.Environment));
        EInvoiceHeader.Purpose := CopyStr(Txt(Envelope, 'purpose'), 1, MaxStrLen(EInvoiceHeader.Purpose));
        EInvoiceHeader.Source := CopyStr(Txt(Envelope, 'source'), 1, MaxStrLen(EInvoiceHeader.Source));

        EInvoiceHeader.UUID := CopyStr(Txt(Payload, 'header.uuid'), 1, MaxStrLen(EInvoiceHeader.UUID));
        EInvoiceHeader."Base Type" := CopyStr(Txt(Payload, 'header.documentType.base'), 1, MaxStrLen(EInvoiceHeader."Base Type"));
        EInvoiceHeader.Modifiers := CopyStr(JoinArray(Payload, 'header.documentType.modifiers'), 1, MaxStrLen(EInvoiceHeader.Modifiers));
        EInvoiceHeader."Issue Date" := Dat(Payload, 'header.issueDate');
        EInvoiceHeader."Due Date" := Dat(Payload, 'header.dueDate');
        EInvoiceHeader."Currency Code" := CopyStr(Txt(Payload, 'header.currency'), 1, MaxStrLen(EInvoiceHeader."Currency Code"));
        EInvoiceHeader."Tax Currency Code" := CopyStr(Txt(Payload, 'header.taxCurrency'), 1, MaxStrLen(EInvoiceHeader."Tax Currency Code"));
        EInvoiceHeader."Exchange Rate" := Dec(Payload, 'header.exchangeRate.rate');
        EInvoiceHeader."Original Invoice No." := CopyStr(Txt(Payload, 'header.referenceId'), 1, MaxStrLen(EInvoiceHeader."Original Invoice No."));
        EInvoiceHeader."Original Invoice Date" := Dat(Payload, 'extensions.peppol_precedingInvoiceIssueDate');
        EInvoiceHeader."Credit Note Reason" := CopyStr(Txt(Payload, 'extensions.ae_creditNoteReasonCode'), 1, MaxStrLen(EInvoiceHeader."Credit Note Reason"));
        EInvoiceHeader."Period Start Date" := Dat(Payload, 'header.invoicePeriod.startDate');
        EInvoiceHeader."Period End Date" := Dat(Payload, 'header.invoicePeriod.endDate');
        EInvoiceHeader."Billing Frequency" := CopyStr(Txt(Payload, 'header.invoicePeriod.frequency'), 1, MaxStrLen(EInvoiceHeader."Billing Frequency"));
        EInvoiceHeader."Invoice Note" := CopyStr(Txt(Payload, 'header.additionalNotes'), 1, MaxStrLen(EInvoiceHeader."Invoice Note"));
        EInvoiceHeader."Payment Means" := CopyStr(Txt(Payload, 'payment.paymentMeans[0].paymentMeansCode'), 1, MaxStrLen(EInvoiceHeader."Payment Means"));
        EInvoiceHeader."Payee IBAN" := CopyStr(Txt(Payload, 'payment.paymentMeans[0].creditTransferInfo.payeeFinancialAccountId'), 1, MaxStrLen(EInvoiceHeader."Payee IBAN"));
        EInvoiceHeader."Payment Terms" := CopyStr(Txt(Payload, 'payment.paymentTerms[0].note'), 1, MaxStrLen(EInvoiceHeader."Payment Terms"));

        EInvoiceHeader."Seller Name" := CopyStr(Txt(Payload, 'parties.seller.name'), 1, MaxStrLen(EInvoiceHeader."Seller Name"));
        EInvoiceHeader."Seller TRN" := CopyStr(Txt(Payload, 'parties.seller.taxIds[0].value'), 1, MaxStrLen(EInvoiceHeader."Seller TRN"));
        EInvoiceHeader."Seller Peppol ID" := CopyStr(Txt(Payload, 'parties.seller.peppolId'), 1, MaxStrLen(EInvoiceHeader."Seller Peppol ID"));
        EInvoiceHeader."Seller Peppol Scheme" := CopyStr(Txt(Payload, 'extensions.peppol_seller_peppolIdScheme'), 1, MaxStrLen(EInvoiceHeader."Seller Peppol Scheme"));
        EInvoiceHeader."Seller Registration Type" := CopyStr(Txt(Payload, 'parties.seller.registrationNumbers[0].type'), 1, MaxStrLen(EInvoiceHeader."Seller Registration Type"));
        EInvoiceHeader."Seller Registration No." := CopyStr(Txt(Payload, 'parties.seller.registrationNumbers[0].value'), 1, MaxStrLen(EInvoiceHeader."Seller Registration No."));
        EInvoiceHeader."Seller Authority Name" := CopyStr(Txt(Payload, 'extensions.ae_seller_authorityName'), 1, MaxStrLen(EInvoiceHeader."Seller Authority Name"));
        EInvoiceHeader."Seller Address" := CopyStr(JoinAddress(Payload, 'parties.seller.address'), 1, MaxStrLen(EInvoiceHeader."Seller Address"));
        EInvoiceHeader."Seller City" := CopyStr(Txt(Payload, 'parties.seller.address.city'), 1, MaxStrLen(EInvoiceHeader."Seller City"));
        EInvoiceHeader."Seller Emirate" := CopyStr(Txt(Payload, 'parties.seller.address.stateOrProvince'), 1, MaxStrLen(EInvoiceHeader."Seller Emirate"));
        EInvoiceHeader."Seller Country" := CopyStr(Txt(Payload, 'parties.seller.address.country'), 1, MaxStrLen(EInvoiceHeader."Seller Country"));

        EInvoiceHeader."Buyer Name" := CopyStr(Txt(Payload, 'parties.buyer.name'), 1, MaxStrLen(EInvoiceHeader."Buyer Name"));
        EInvoiceHeader."Buyer TRN" := CopyStr(Txt(Payload, 'parties.buyer.taxIds[0].value'), 1, MaxStrLen(EInvoiceHeader."Buyer TRN"));
        EInvoiceHeader."Buyer Peppol ID" := CopyStr(Txt(Payload, 'parties.buyer.peppolId'), 1, MaxStrLen(EInvoiceHeader."Buyer Peppol ID"));
        EInvoiceHeader."Buyer Peppol Scheme" := CopyStr(Txt(Payload, 'extensions.peppol_buyer_peppolIdScheme'), 1, MaxStrLen(EInvoiceHeader."Buyer Peppol Scheme"));
        EInvoiceHeader."Buyer Registration Type" := CopyStr(Txt(Payload, 'parties.buyer.registrationNumbers[0].type'), 1, MaxStrLen(EInvoiceHeader."Buyer Registration Type"));
        EInvoiceHeader."Buyer Registration No." := CopyStr(Txt(Payload, 'parties.buyer.registrationNumbers[0].value'), 1, MaxStrLen(EInvoiceHeader."Buyer Registration No."));
        EInvoiceHeader."Buyer Authority Name" := CopyStr(Txt(Payload, 'extensions.ae_buyer_authorityName'), 1, MaxStrLen(EInvoiceHeader."Buyer Authority Name"));
        EInvoiceHeader."Buyer Address" := CopyStr(JoinAddress(Payload, 'parties.buyer.address'), 1, MaxStrLen(EInvoiceHeader."Buyer Address"));
        EInvoiceHeader."Buyer City" := CopyStr(Txt(Payload, 'parties.buyer.address.city'), 1, MaxStrLen(EInvoiceHeader."Buyer City"));
        EInvoiceHeader."Buyer Emirate" := CopyStr(Txt(Payload, 'parties.buyer.address.stateOrProvince'), 1, MaxStrLen(EInvoiceHeader."Buyer Emirate"));
        EInvoiceHeader."Buyer Country" := CopyStr(Txt(Payload, 'parties.buyer.address.country'), 1, MaxStrLen(EInvoiceHeader."Buyer Country"));
        EInvoiceHeader."Beneficiary ID" := CopyStr(Txt(Payload, 'extensions.ae_beneficiaryId'), 1, MaxStrLen(EInvoiceHeader."Beneficiary ID"));

        EInvoiceHeader."Total Taxable Amount" := Dec(Payload, 'totals.totalAmountExcludingTax');
        EInvoiceHeader."Total VAT Amount" := Dec(Payload, 'totals.totalTaxAmount');
        EInvoiceHeader."Total Incl. VAT" := Dec(Payload, 'totals.totalAmountIncludingTax');
        EInvoiceHeader."Amount Due" := Dec(Payload, 'totals.amountDue');
        EInvoiceHeader."Total Incl. VAT (AED)" := Dec(Payload, 'extensions.ae_totalAmountIncludingTaxInAED');
        EInvoiceHeader."Total VAT (AED)" := Dec(Payload, 'extensions.peppol_totalTaxAmountInTaxCurrency');
        if EInvoiceHeader."Currency Code" = 'AED' then begin
            EInvoiceHeader."Total Incl. VAT (AED)" := EInvoiceHeader."Total Incl. VAT";
            EInvoiceHeader."Total VAT (AED)" := EInvoiceHeader."Total VAT Amount";
        end;
        EInvoiceHeader.Modify();

        if not Payload.Get('lineItems', Token) then
            exit;
        if not Token.IsArray() then
            exit;
        Lines := Token.AsArray();
        LineIndex := 0;
        foreach LineToken in Lines do begin
            LineIndex += 1;
            if LineToken.IsObject() then
                InsertLine(EInvoiceHeader, LineIndex, LineToken.AsObject(), SourceLineNos);
        end;
    end;

    local procedure InsertLine(EInvoiceHeader: Record "I2I E-Invoice Header"; LineIndex: Integer; LineObject: JsonObject; SourceLineNos: List of [Integer])
    var
        EInvoiceLine: Record "I2I E-Invoice Line";
    begin
        EInvoiceLine.Init();
        EInvoiceLine."Entry No." := EInvoiceHeader."Entry No.";
        EInvoiceLine."Line No." := LineIndex;
        EInvoiceLine."Document Type" := EInvoiceHeader."Document Type";
        EInvoiceLine."Document No." := EInvoiceHeader."Document No.";
        if LineIndex <= SourceLineNos.Count() then
            EInvoiceLine."Source Line No." := SourceLineNos.Get(LineIndex);
        SetSourceTypeAndNo(EInvoiceLine);

        EInvoiceLine."Line ID" := CopyStr(Txt(LineObject, 'id'), 1, MaxStrLen(EInvoiceLine."Line ID"));
        EInvoiceLine.Name := CopyStr(Txt(LineObject, 'name'), 1, MaxStrLen(EInvoiceLine.Name));
        EInvoiceLine.Description := CopyStr(Txt(LineObject, 'description'), 1, MaxStrLen(EInvoiceLine.Description));
        EInvoiceLine.Quantity := Dec(LineObject, 'quantity');
        EInvoiceLine."Unit Code" := CopyStr(Txt(LineObject, 'unitCode'), 1, MaxStrLen(EInvoiceLine."Unit Code"));
        EInvoiceLine."Net Price" := Dec(LineObject, 'price.amount');
        EInvoiceLine."Gross Price" := Dec(LineObject, 'price.grossPrice');
        EInvoiceLine."Base Quantity" := Dec(LineObject, 'price.baseQuantity');
        EInvoiceLine."Taxable Amount" := Dec(LineObject, 'lineTaxableValue');
        EInvoiceLine."Tax Category" := CopyStr(Txt(LineObject, 'taxCategory'), 1, MaxStrLen(EInvoiceLine."Tax Category"));
        EInvoiceLine."Tax Rate" := Dec(LineObject, 'taxRate');
        EInvoiceLine."VAT Amount" := Dec(LineObject, 'taxAmount');
        EInvoiceLine."Line Total" := Dec(LineObject, 'lineTotal');
        EInvoiceLine."Exemption Reason" := CopyStr(Txt(LineObject, 'taxExemptionReason'), 1, MaxStrLen(EInvoiceLine."Exemption Reason"));
        EInvoiceLine."Exemption Reason Code" := CopyStr(Txt(LineObject, 'taxExemptionReasonCode'), 1, MaxStrLen(EInvoiceLine."Exemption Reason Code"));
        EInvoiceLine."Item Type" := CopyStr(Txt(LineObject, 'extensions.ae_itemType'), 1, MaxStrLen(EInvoiceLine."Item Type"));
        EInvoiceLine."SAC Code" := CopyStr(Txt(LineObject, 'extensions.ae_serviceAccountingCode'), 1, MaxStrLen(EInvoiceLine."SAC Code"));
        EInvoiceLine."HS Code" := CopyStr(Txt(LineObject, 'commodityClassification.code'), 1, MaxStrLen(EInvoiceLine."HS Code"));
        EInvoiceLine."Line Amount (AED)" := Dec(LineObject, 'extensions.ae_lineAmountInAED');
        EInvoiceLine."VAT Amount (AED)" := Dec(LineObject, 'extensions.ae_vatLineAmountInAED');
        EInvoiceLine.Status := EInvoiceLine.Status::Valid;
        EInvoiceLine.Insert();
    end;

    local procedure SetSourceTypeAndNo(var EInvoiceLine: Record "I2I E-Invoice Line")
    var
        SalesInvoiceLine: Record "Sales Invoice Line";
        SalesCrMemoLine: Record "Sales Cr.Memo Line";
    begin
        case EInvoiceLine."Document Type" of
            EInvoiceLine."Document Type"::Invoice:
                if SalesInvoiceLine.Get(EInvoiceLine."Document No.", EInvoiceLine."Source Line No.") then begin
                    EInvoiceLine.Type := SalesInvoiceLine.Type;
                    EInvoiceLine."No." := SalesInvoiceLine."No.";
                end;
            EInvoiceLine."Document Type"::"Credit Memo":
                if SalesCrMemoLine.Get(EInvoiceLine."Document No.", EInvoiceLine."Source Line No.") then begin
                    EInvoiceLine.Type := SalesCrMemoLine.Type;
                    EInvoiceLine."No." := SalesCrMemoLine."No.";
                end;
        end;
    end;

    local procedure InsertComplyanceErrors(EInvoiceHeader: Record "I2I E-Invoice Header"; ResponsePayload: Text)
    var
        Root: JsonObject;
        Token: JsonToken;
        ErrorToken: JsonToken;
        ErrorObject: JsonObject;
        GetsPath: Text;
        ErrorCode: Text;
        MessageText: Text;
    begin
        if ResponsePayload = '' then
            exit;
        if not Root.ReadFrom(ResponsePayload) then
            exit;
        if not Root.SelectToken('success.data.errors', Token) then
            if not Root.SelectToken('success.errors', Token) then
                if not Root.SelectToken('data.errors', Token) then
                    if not Root.SelectToken('errors', Token) then
                        exit;
        if not Token.IsArray() then
            exit;

        foreach ErrorToken in Token.AsArray() do begin
            GetsPath := '';
            ErrorCode := '';
            MessageText := '';
            if ErrorToken.IsObject() then begin
                ErrorObject := ErrorToken.AsObject();
                GetsPath := Txt(ErrorObject, 'getsPath');
                if GetsPath = '' then
                    GetsPath := Txt(ErrorObject, 'path');
                ErrorCode := Txt(ErrorObject, 'code');
                MessageText := Txt(ErrorObject, 'message');
            end else
                if ErrorToken.IsValue() then
                    MessageText := ErrorToken.AsValue().AsText();
            if (MessageText <> '') or (GetsPath <> '') then
                InsertError(EInvoiceHeader, LineNoFromPath(GetsPath), Enum::"I2I E-Inv. Error Source"::Complyance, GetsPath, ErrorCode, MessageText);
        end;
    end;

    local procedure LineNoFromPath(GetsPath: Text): Integer
    var
        StartPos: Integer;
        EndPos: Integer;
        IndexText: Text;
        Index: Integer;
    begin
        StartPos := StrPos(GetsPath, 'lineItems[');
        if StartPos = 0 then
            exit(0);
        IndexText := CopyStr(GetsPath, StartPos + StrLen('lineItems['));
        EndPos := StrPos(IndexText, ']');
        if EndPos <= 1 then
            exit(0);
        if not Evaluate(Index, CopyStr(IndexText, 1, EndPos - 1)) then
            exit(0);
        exit(Index + 1);
    end;

    local procedure InsertError(EInvoiceHeader: Record "I2I E-Invoice Header"; LineNo: Integer; Source: Enum "I2I E-Inv. Error Source"; GetsPath: Text; ErrorCode: Text; MessageText: Text)
    var
        EInvoiceError: Record "I2I E-Invoice Error";
        NextErrorNo: Integer;
    begin
        EInvoiceError.SetRange("Entry No.", EInvoiceHeader."Entry No.");
        if EInvoiceError.FindLast() then
            NextErrorNo := EInvoiceError."Error No." + 1
        else
            NextErrorNo := 1;

        EInvoiceError.Init();
        EInvoiceError."Entry No." := EInvoiceHeader."Entry No.";
        EInvoiceError."Error No." := NextErrorNo;
        EInvoiceError."Line No." := LineNo;
        EInvoiceError."Document Type" := EInvoiceHeader."Document Type";
        EInvoiceError."Document No." := EInvoiceHeader."Document No.";
        EInvoiceError.Source := Source;
        EInvoiceError."GETS Path" := CopyStr(GetsPath, 1, MaxStrLen(EInvoiceError."GETS Path"));
        EInvoiceError."Error Code" := CopyStr(ErrorCode, 1, MaxStrLen(EInvoiceError."Error Code"));
        EInvoiceError.Message := CopyStr(MessageText, 1, MaxStrLen(EInvoiceError.Message));
        EInvoiceError."Attempt No." := EInvoiceHeader."Attempt Count";
        EInvoiceError."Created At" := CurrentDateTime();
        EInvoiceError.Severity := EInvoiceError.Severity::Error;
        EInvoiceError.Insert();
    end;

    local procedure FindLineBySourceLineNo(EntryNo: Integer; SourceLineNo: Integer): Integer
    var
        EInvoiceLine: Record "I2I E-Invoice Line";
    begin
        if SourceLineNo = 0 then
            exit(0);
        EInvoiceLine.SetCurrentKey("Entry No.", "Source Line No.");
        EInvoiceLine.SetRange("Entry No.", EntryNo);
        EInvoiceLine.SetRange("Source Line No.", SourceLineNo);
        if EInvoiceLine.FindFirst() then
            exit(EInvoiceLine."Line No.");
        exit(0);
    end;

    local procedure UpdateLineStatuses(EntryNo: Integer)
    var
        EInvoiceLine: Record "I2I E-Invoice Line";
        EInvoiceError: Record "I2I E-Invoice Error";
        MessageText: Text;
        HasError: Boolean;
        HasWarning: Boolean;
    begin
        EInvoiceLine.SetRange("Entry No.", EntryNo);
        if not EInvoiceLine.FindSet(true) then
            exit;
        repeat
            MessageText := '';
            HasError := false;
            HasWarning := false;
            EInvoiceError.SetRange("Entry No.", EntryNo);
            EInvoiceError.SetRange("Line No.", EInvoiceLine."Line No.");
            EInvoiceError.SetRange(Severity, EInvoiceError.Severity::Error);
            if EInvoiceError.FindSet() then
                repeat
                    HasError := true;
                    if MessageText <> '' then
                        MessageText += '; ';
                    MessageText += EInvoiceError.Message;
                until EInvoiceError.Next() = 0;
            EInvoiceError.SetRange(Severity, EInvoiceError.Severity::Warning);
            if EInvoiceError.FindSet() then
                repeat
                    HasWarning := true;
                    if MessageText <> '' then
                        MessageText += '; ';
                    MessageText += EInvoiceError.Message;
                until EInvoiceError.Next() = 0;
            EInvoiceError.SetRange(Severity);
            if HasError then
                EInvoiceLine.Status := EInvoiceLine.Status::Error
            else
                if HasWarning then
                    EInvoiceLine.Status := EInvoiceLine.Status::Warning
                else
                    EInvoiceLine.Status := EInvoiceLine.Status::Valid;
            EInvoiceLine."Error Message" := CopyStr(MessageText, 1, MaxStrLen(EInvoiceLine."Error Message"));
            EInvoiceLine.Modify();
        until EInvoiceLine.Next() = 0;
    end;

    local procedure DeleteLinesAndErrors(EInvoiceHeader: Record "I2I E-Invoice Header"; IncludeComplyanceErrors: Boolean)
    var
        EInvoiceLine: Record "I2I E-Invoice Line";
        EInvoiceError: Record "I2I E-Invoice Error";
    begin
        EInvoiceLine.SetRange("Entry No.", EInvoiceHeader."Entry No.");
        EInvoiceLine.DeleteAll();
        EInvoiceError.SetRange("Entry No.", EInvoiceHeader."Entry No.");
        if not IncludeComplyanceErrors then
            EInvoiceError.SetRange(Source, EInvoiceError.Source::"BC Check");
        EInvoiceError.DeleteAll();
    end;

    local procedure DeleteComplyanceErrors(EntryNo: Integer)
    var
        EInvoiceError: Record "I2I E-Invoice Error";
    begin
        EInvoiceError.SetRange("Entry No.", EntryNo);
        EInvoiceError.SetRange(Source, EInvoiceError.Source::Complyance);
        EInvoiceError.DeleteAll();
    end;

    local procedure Txt(Source: JsonObject; Path: Text): Text
    var
        Token: JsonToken;
    begin
        if not Source.SelectToken(Path, Token) then
            exit('');
        if not Token.IsValue() then
            exit('');
        if Token.AsValue().IsNull() then
            exit('');
        exit(Token.AsValue().AsText());
    end;

    local procedure Dec(Source: JsonObject; Path: Text): Decimal
    var
        Token: JsonToken;
    begin
        if not Source.SelectToken(Path, Token) then
            exit(0);
        if not Token.IsValue() then
            exit(0);
        if Token.AsValue().IsNull() then
            exit(0);
        exit(Token.AsValue().AsDecimal());
    end;

    local procedure Dat(Source: JsonObject; Path: Text): Date
    var
        Value: Date;
    begin
        if not Evaluate(Value, Txt(Source, Path), 9) then
            exit(0D);
        exit(Value);
    end;

    local procedure JoinArray(Source: JsonObject; Path: Text): Text
    var
        Token: JsonToken;
        ItemToken: JsonToken;
        Result: Text;
    begin
        if not Source.SelectToken(Path, Token) then
            exit('');
        if not Token.IsArray() then
            exit('');
        foreach ItemToken in Token.AsArray() do
            if ItemToken.IsValue() then begin
                if Result <> '' then
                    Result += ', ';
                Result += ItemToken.AsValue().AsText();
            end;
        exit(Result);
    end;

    local procedure JoinAddress(Source: JsonObject; Path: Text): Text
    var
        Result: Text;
    begin
        Result := Txt(Source, Path + '.addressLine1');
        if Txt(Source, Path + '.addressLine2') <> '' then
            Result += ', ' + Txt(Source, Path + '.addressLine2');
        exit(Result);
    end;
}
