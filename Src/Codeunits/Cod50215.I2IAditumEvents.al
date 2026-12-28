codeunit 50215 "I2I Aditum Events"
{
    // Keeps the selected reason code in memory between the page action and the credit memo creation.
    // The Transaction Type is copied by codeunit "E-Invoice Events" (credit memo and the new draft invoice).
    SingleInstance = true;

    var
        SelectedReasonCode: Code[10];
        SelectedInvoiceNo: Code[20];
        ReasonCodeRequiredErr: Label 'You must select a reason code to correct or cancel this invoice.';

    // Posted Sales Invoice card: Correct and Cancel
    [EventSubscriber(ObjectType::Page, Page::"Posted Sales Invoice", OnBeforeActionEvent, CorrectInvoice, false, false)]
    local procedure PostedSalesInvoice_OnBeforeCorrect(var Rec: Record "Sales Invoice Header")
    begin
        AskReasonCode(Rec);
    end;

    [EventSubscriber(ObjectType::Page, Page::"Posted Sales Invoice", OnBeforeActionEvent, CancelInvoice, false, false)]
    local procedure PostedSalesInvoice_OnBeforeCancel(var Rec: Record "Sales Invoice Header")
    begin
        AskReasonCode(Rec);
    end;

    // Posted Sales Invoices list: Correct and Cancel
    [EventSubscriber(ObjectType::Page, Page::"Posted Sales Invoices", OnBeforeActionEvent, CorrectInvoice, false, false)]
    local procedure PostedSalesInvoices_OnBeforeCorrect(var Rec: Record "Sales Invoice Header")
    begin
        AskReasonCode(Rec);
    end;

    [EventSubscriber(ObjectType::Page, Page::"Posted Sales Invoices", OnBeforeActionEvent, CancelInvoice, false, false)]
    local procedure PostedSalesInvoices_OnBeforeCancel(var Rec: Record "Sales Invoice Header")
    begin
        AskReasonCode(Rec);
    end;

    // Runs after BC creates the corrective credit memo and before it is posted.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Correct Posted Sales Invoice", OnAfterCreateCorrectiveSalesCrMemo, '', false, false)]
    local procedure SetReasonCodeOnCorrectiveCrMemo(SalesInvoiceHeader: Record "Sales Invoice Header"; var SalesHeader: Record "Sales Header"; var CancellingOnly: Boolean)
    begin
        if (SelectedReasonCode = '') or (SelectedInvoiceNo <> SalesInvoiceHeader."No.") then
            exit;

        SalesHeader.Validate("Reason Code", SelectedReasonCode);
        SalesHeader.Modify(true);
        ClearSelection();
    end;

    // Opens the "Select Reason Code" dialog. If the user cancels, the Correct/Cancel action stops.
    local procedure AskReasonCode(SalesInvoiceHeader: Record "Sales Invoice Header")
    var
        ReasonCodeDialog: Page "I2I Reason Code";
        EInvHelper: Codeunit "I2I E-Inv. Data Helper";
    begin
        ClearSelection();
        // No popup while e-invoicing is switched off on E-Invoice Setup; Correct/Cancel work as standard.
        if not EInvHelper.IsEnabled() then
            exit;
        ReasonCodeDialog.SetInvoiceNo(SalesInvoiceHeader."No.");
        if ReasonCodeDialog.RunModal() <> Action::OK then
            Error(ReasonCodeRequiredErr);
        if ReasonCodeDialog.GetReasonCode() = '' then
            Error(ReasonCodeRequiredErr);

        SelectedReasonCode := ReasonCodeDialog.GetReasonCode();
        SelectedInvoiceNo := SalesInvoiceHeader."No.";
    end;

    local procedure ClearSelection()
    begin
        SelectedReasonCode := '';
        SelectedInvoiceNo := '';
    end;
}
