codeunit 50210 "I2I E-Invoice Post Validator"
{
    Permissions = tabledata "Sales Invoice Header" = RM, tabledata "Sales Cr.Memo Header" = RM;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Sales-Post", 'OnBeforePostSalesDoc', '', false, false)]
    local procedure ValidateSalesDocumentBeforePosting(var SalesHeader: Record "Sales Header"; CommitIsSuppressed: Boolean; PreviewMode: Boolean; var HideProgressWindow: Boolean; var IsHandled: Boolean; var CalledBy: Integer)
    var
        Validator: Codeunit "I2I E-Invoice Validator";
        Helper: Codeunit "I2I E-Inv. Data Helper";
        Errors: List of [Text];
    begin
        if not (SalesHeader."Document Type" in [SalesHeader."Document Type"::Order, SalesHeader."Document Type"::Invoice, SalesHeader."Document Type"::"Credit Memo", SalesHeader."Document Type"::"Return Order"]) then
            exit;
        if (SalesHeader."Document Type" in [SalesHeader."Document Type"::Order, SalesHeader."Document Type"::"Return Order"]) and not SalesHeader.Invoice then
            exit;
        if not IsEInvoicingActive(SalesHeader."Posting Date") then
            exit;
        // The user must run Validate E-Invoice first, and nothing may change after it passed.
        if not PreviewMode then begin
            if not SalesHeader."I2I E-Invoice Validated" then
                Error(NotValidatedErr, SalesHeader."Document Type", SalesHeader."No.");
            if SalesHeader."I2I E-Inv. Validation Hash" <> Helper.GetDocumentFingerprint(SalesHeader) then
                Error(ChangedAfterValidationErr, SalesHeader."Document Type", SalesHeader."No.");
        end;
        if not Validator.CheckBeforePosting(SalesHeader, Errors) then
            Error(PostingBlockedErr, Validator.FormatValidationErrors(Errors));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Sales-Post", 'OnAfterPostSalesDoc', '', false, false)]
    local procedure SetEInvoiceStatusOpenAfterPosting(var SalesHeader: Record "Sales Header"; var GenJnlPostLine: Codeunit "Gen. Jnl.-Post Line"; SalesShptHdrNo: Code[20]; RetRcpHdrNo: Code[20]; SalesInvHdrNo: Code[20]; SalesCrMemoHdrNo: Code[20]; CommitIsSuppressed: Boolean; InvtPickPutaway: Boolean; var CustLedgerEntry: Record "Cust. Ledger Entry"; WhseShip: Boolean; WhseReceiv: Boolean; PreviewMode: Boolean)
    var
        SalesInvoiceHeader: Record "Sales Invoice Header";
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
    begin
        if PreviewMode then
            exit;

        if SalesInvHdrNo <> '' then
            if SalesInvoiceHeader.Get(SalesInvHdrNo) then
                if IsEInvoicingActive(SalesInvoiceHeader."Posting Date") then begin
                    SalesInvoiceHeader."I2I E-Invoice Status" := SalesInvoiceHeader."I2I E-Invoice Status"::Open;
                    SalesInvoiceHeader.Modify();
                end;

        if SalesCrMemoHdrNo <> '' then
            if SalesCrMemoHeader.Get(SalesCrMemoHdrNo) then
                if IsEInvoicingActive(SalesCrMemoHeader."Posting Date") then begin
                    SalesCrMemoHeader."I2I E-Invoice Status" := SalesCrMemoHeader."I2I E-Invoice Status"::Open;
                    SalesCrMemoHeader.Modify();
                end;
    end;

    local procedure IsEInvoicingActive(PostingDate: Date): Boolean
    var
        Helper: Codeunit "I2I E-Inv. Data Helper";
    begin
        exit(Helper.IsEInvoicingActive(PostingDate));
    end;

    var
        NotValidatedErr: Label '%1 %2 has not passed e-invoice validation. Choose Validate E-Invoice, fix any errors, and then post.', Comment = '%1 = document type, %2 = no.';
        ChangedAfterValidationErr: Label '%1 %2 was changed after it passed e-invoice validation. Choose Validate E-Invoice again before posting.', Comment = '%1 = document type, %2 = no.';
        PostingBlockedErr: Label 'Posting was stopped. Fix the following for e-invoicing:%1', Comment = '%1 = list of errors';
}
