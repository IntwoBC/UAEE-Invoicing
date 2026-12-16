codeunit 50202 "I2I E-Invoice Sender"
{
    Permissions = tabledata "Sales Invoice Header" = RM, tabledata "Sales Cr.Memo Header" = RM, tabledata "I2I E-Invoice Log Entry" = R;

    trigger OnRun()
    var
        Setup: Record "I2I E-Invoice Setup";
        FromDate: Date;
        ProcessedCount: Integer;
    begin
        if not Setup.Get() then
            exit;
        if not Setup."I2I Enabled" then
            exit;
        FromDate := Setup.GetScopeStartDate();
        if FromDate = 0D then
            exit;
        SendEInvoice(FromDate, ProcessedCount);
        SendECreditNote(FromDate, ProcessedCount);
    end;

    procedure SendDocument(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20])
    var
        SalesInvoiceHeader: Record "Sales Invoice Header";
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
        Helper: Codeunit "I2I E-Inv. Data Helper";
    begin
        Helper.TestDocumentInScope(DocumentType, DocumentNo);
        case DocumentType of
            DocumentType::Invoice:
                if SalesInvoiceHeader.Get(DocumentNo) then
                    ProcessInvoice(SalesInvoiceHeader);
            DocumentType::"Credit Memo":
                if SalesCrMemoHeader.Get(DocumentNo) then
                    ProcessCreditNote(SalesCrMemoHeader);
        end;
    end;

    local procedure SendEInvoice(FromDate: Date; var ProcessedCount: Integer)
    var
        SalesInvoiceHeader: Record "Sales Invoice Header";
        DocumentNos: List of [Code[20]];
        DocumentNo: Code[20];
    begin
        SalesInvoiceHeader.SetRange("I2I E-Invoice Status", Enum::"I2I E-Invoice Status"::Open);
        SalesInvoiceHeader.SetFilter("Posting Date", '>=%1', FromDate);
        if SalesInvoiceHeader.FindSet() then
            repeat
                DocumentNos.Add(SalesInvoiceHeader."No.");
                ProcessedCount += 1;
            until (SalesInvoiceHeader.Next() = 0) or (ProcessedCount >= 50);

        foreach DocumentNo in DocumentNos do
            if SalesInvoiceHeader.Get(DocumentNo) then
                if SalesInvoiceHeader."I2I E-Invoice Status" = SalesInvoiceHeader."I2I E-Invoice Status"::Open then
                    ProcessInvoice(SalesInvoiceHeader);
    end;

    local procedure SendECreditNote(FromDate: Date; var ProcessedCount: Integer)
    var
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
        DocumentNos: List of [Code[20]];
        DocumentNo: Code[20];
    begin
        if ProcessedCount >= 50 then
            exit;

        SalesCrMemoHeader.SetRange("I2I E-Invoice Status", Enum::"I2I E-Invoice Status"::Open);
        SalesCrMemoHeader.SetFilter("Posting Date", '>=%1', FromDate);
        if SalesCrMemoHeader.FindSet() then
            repeat
                DocumentNos.Add(SalesCrMemoHeader."No.");
                ProcessedCount += 1;
            until (SalesCrMemoHeader.Next() = 0) or (ProcessedCount >= 50);

        foreach DocumentNo in DocumentNos do
            if SalesCrMemoHeader.Get(DocumentNo) then
                if SalesCrMemoHeader."I2I E-Invoice Status" = SalesCrMemoHeader."I2I E-Invoice Status"::Open then
                    ProcessCreditNote(SalesCrMemoHeader);
    end;

    local procedure ProcessInvoice(var SalesInvoiceHeader: Record "Sales Invoice Header")
    var
        LogEntry: Record "I2I E-Invoice Log Entry";
        LogMgt: Codeunit "I2I E-Invoice Log Mgt.";
        EntryNo: Integer;
    begin
        if SalesInvoiceHeader."I2I E-Invoice Status" <> SalesInvoiceHeader."I2I E-Invoice Status"::Open then
            exit;

        EntryNo := LogMgt.StartEntry(Enum::"Sales Document Type"::Invoice, SalesInvoiceHeader."No.");
        LogEntry.Get(EntryNo);
        SalesInvoiceHeader."I2I E-Invoice Status" := SalesInvoiceHeader."I2I E-Invoice Status"::"In Progress";
        SalesInvoiceHeader.Modify();
        Commit();

        if not Codeunit.Run(Codeunit::"I2I E-Invoice Doc. Processor", LogEntry) then
            HandleProcessError(Enum::"Sales Document Type"::Invoice, SalesInvoiceHeader."No.", EntryNo, GetLastErrorText());
    end;

    local procedure ProcessCreditNote(var SalesCrMemoHeader: Record "Sales Cr.Memo Header")
    var
        LogEntry: Record "I2I E-Invoice Log Entry";
        LogMgt: Codeunit "I2I E-Invoice Log Mgt.";
        EntryNo: Integer;
    begin
        if SalesCrMemoHeader."I2I E-Invoice Status" <> SalesCrMemoHeader."I2I E-Invoice Status"::Open then
            exit;

        EntryNo := LogMgt.StartEntry(Enum::"Sales Document Type"::"Credit Memo", SalesCrMemoHeader."No.");
        LogEntry.Get(EntryNo);
        SalesCrMemoHeader."I2I E-Invoice Status" := SalesCrMemoHeader."I2I E-Invoice Status"::"In Progress";
        SalesCrMemoHeader.Modify();
        Commit();

        if not Codeunit.Run(Codeunit::"I2I E-Invoice Doc. Processor", LogEntry) then
            HandleProcessError(Enum::"Sales Document Type"::"Credit Memo", SalesCrMemoHeader."No.", EntryNo, GetLastErrorText());
    end;

    local procedure HandleProcessError(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]; EntryNo: Integer; ErrorMessage: Text)
    var
        InvoiceHeader: Record "Sales Invoice Header";
        CreditMemoHeader: Record "Sales Cr.Memo Header";
        LogEntry: Record "I2I E-Invoice Log Entry";
        LogMgt: Codeunit "I2I E-Invoice Log Mgt.";
        HeaderMgt: Codeunit "I2I E-Invoice Header Mgt.";
        APIClient: Codeunit "I2I E-Invoice API Client";
        DocumentStatus: Enum "I2I E-Invoice Status";
        LogStatus: Enum "I2I E-Invoice Status";
        EventType: Enum "I2I E-Invoice Event Type";
    begin
        ErrorMessage := APIClient.ExplainRuntimeError(ErrorMessage);
        LogEntry.Get(EntryNo);
        if LogEntry."I2I Event Type" <> LogEntry."I2I Event Type"::"Request Sent" then begin
            EventType := EventType::"Validation Failed";
            DocumentStatus := DocumentStatus::Error;
            LogStatus := LogStatus::Error;
        end else begin
            EventType := EventType::"Technical Error";
            if LogMgt.HasTechnicalRetriesRemaining(EntryNo) then begin
                DocumentStatus := DocumentStatus::Open;
                LogStatus := LogStatus::"In Progress";
            end else begin
                DocumentStatus := DocumentStatus::Error;
                LogStatus := LogStatus::Error;
            end;
        end;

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

        LogMgt.UpdateEntry(EntryNo, EventType, LogStatus, 0, '', ErrorMessage, '', '');
        HeaderMgt.RecordTechnicalError(DocumentType, DocumentNo, 0, ErrorMessage);
        Commit();
    end;
}
