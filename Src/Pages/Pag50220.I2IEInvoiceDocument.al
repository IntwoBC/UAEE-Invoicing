page 50220 "I2I E-Invoice Document"
{
    ApplicationArea = All;
    Caption = 'E-Invoice';
    PageType = Document;
    SourceTable = "I2I E-Invoice Header";
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;
    DataCaptionFields = "Document Type", "Document No.";

    layout
    {
        area(Content)
        {
            group(InvoiceDetails)
            {
                Caption = 'Invoice Details';

                field("Document Type"; Rec."Document Type")
                {
                    ToolTip = 'Specifies the document type.';
                }
                field("Document No."; Rec."Document No.")
                {
                    ToolTip = 'Specifies the document no.';
                }
                field("Status"; Rec."Status")
                {
                    StyleExpr = StatusStyle;
                }
                field("FTA Status"; Rec."FTA Status")
                {
                    StyleExpr = FTAStatusStyle;
                }
                field("Posting Date"; Rec."Posting Date")
                {
                    ToolTip = 'Specifies the posting date.';
                }
                field("Base Type"; Rec."Base Type")
                {
                    ToolTip = 'Specifies the base type.';
                }
                field("Modifiers"; Rec."Modifiers")
                {
                    ToolTip = 'Specifies the modifiers.';
                }
                field("Issue Date"; Rec."Issue Date")
                {
                    ToolTip = 'Specifies the issue date.';
                }
                field("Due Date"; Rec."Due Date")
                {
                    ToolTip = 'Specifies the due date.';
                }
                field("UUID"; Rec."UUID")
                {
                    ToolTip = 'Specifies the uuid.';
                }
                field("Currency Code"; Rec."Currency Code")
                {
                    ToolTip = 'Specifies the currency code.';
                }
                field("Tax Currency Code"; Rec."Tax Currency Code")
                {
                    ToolTip = 'Specifies the tax currency code.';
                }
                field("Exchange Rate"; Rec."Exchange Rate")
                {
                    ToolTip = 'Specifies the exchange rate.';
                }
                field("Original Invoice No."; Rec."Original Invoice No.")
                {
                    ToolTip = 'Specifies the original invoice no.';
                }
                field("Original Invoice Date"; Rec."Original Invoice Date")
                {
                    ToolTip = 'Specifies the original invoice date.';
                }
                field("Credit Note Reason"; Rec."Credit Note Reason")
                {
                    ToolTip = 'Specifies the credit note reason.';
                }
                field("Period Start Date"; Rec."Period Start Date")
                {
                    ToolTip = 'Specifies the period start date.';
                }
                field("Period End Date"; Rec."Period End Date")
                {
                    ToolTip = 'Specifies the period end date.';
                }
                field("Billing Frequency"; Rec."Billing Frequency")
                {
                    ToolTip = 'Specifies the billing frequency.';
                }
                field("Invoice Note"; Rec."Invoice Note")
                {
                    ToolTip = 'Specifies the invoice note sent to Complyance. It holds the Billing Frequency Note when Billing Frequency is Others.';
                    MultiLine = true;
                }
                field("Payment Means"; Rec."Payment Means")
                {
                    ToolTip = 'Specifies the payment means.';
                }
                field("Payee IBAN"; Rec."Payee IBAN")
                {
                    ToolTip = 'Specifies the payee iban.';
                }
                field("Payment Terms"; Rec."Payment Terms")
                {
                    ToolTip = 'Specifies the payment terms.';
                }
            }
            group(Seller)
            {
                Caption = 'Seller';

                field("Seller Name"; Rec."Seller Name")
                {
                    ToolTip = 'Specifies the seller name.';
                }
                field("Seller TRN"; Rec."Seller TRN")
                {
                    ToolTip = 'Specifies the seller trn.';
                }
                field("Seller Peppol ID"; Rec."Seller Peppol ID")
                {
                    ToolTip = 'Specifies the seller peppol id.';
                }
                field("Seller Peppol Scheme"; Rec."Seller Peppol Scheme")
                {
                    ToolTip = 'Specifies the seller peppol scheme.';
                }
                field("Seller Registration Type"; Rec."Seller Registration Type")
                {
                    ToolTip = 'Specifies the seller registration type.';
                }
                field("Seller Registration No."; Rec."Seller Registration No.")
                {
                    ToolTip = 'Specifies the seller registration no.';
                }
                field("Seller Authority Name"; Rec."Seller Authority Name")
                {
                    ToolTip = 'Specifies the seller authority name.';
                }
                field("Seller Address"; Rec."Seller Address")
                {
                    ToolTip = 'Specifies the seller address.';
                }
                field("Seller City"; Rec."Seller City")
                {
                    ToolTip = 'Specifies the seller city.';
                }
                field("Seller Emirate"; Rec."Seller Emirate")
                {
                    ToolTip = 'Specifies the seller emirate.';
                }
                field("Seller Country"; Rec."Seller Country")
                {
                    ToolTip = 'Specifies the seller country.';
                }
            }
            group(Buyer)
            {
                Caption = 'Buyer';

                field("Customer No."; Rec."Customer No.")
                {
                    ToolTip = 'Specifies the customer no.';
                }
                field("Buyer Name"; Rec."Buyer Name")
                {
                    ToolTip = 'Specifies the buyer name.';
                }
                field("Buyer TRN"; Rec."Buyer TRN")
                {
                    ToolTip = 'Specifies the buyer trn.';
                }
                field("Buyer Peppol ID"; Rec."Buyer Peppol ID")
                {
                    ToolTip = 'Specifies the buyer peppol id.';
                }
                field("Buyer Peppol Scheme"; Rec."Buyer Peppol Scheme")
                {
                    ToolTip = 'Specifies the buyer peppol scheme.';
                }
                field("Buyer Registration Type"; Rec."Buyer Registration Type")
                {
                    ToolTip = 'Specifies the buyer registration type.';
                }
                field("Buyer Registration No."; Rec."Buyer Registration No.")
                {
                    ToolTip = 'Specifies the buyer registration no.';
                }
                field("Buyer Authority Name"; Rec."Buyer Authority Name")
                {
                    ToolTip = 'Specifies the buyer authority name.';
                }
                field("Buyer Address"; Rec."Buyer Address")
                {
                    ToolTip = 'Specifies the buyer address.';
                }
                field("Buyer City"; Rec."Buyer City")
                {
                    ToolTip = 'Specifies the buyer city.';
                }
                field("Buyer Emirate"; Rec."Buyer Emirate")
                {
                    ToolTip = 'Specifies the buyer emirate.';
                }
                field("Buyer Country"; Rec."Buyer Country")
                {
                    ToolTip = 'Specifies the buyer country.';
                }
                field("Beneficiary ID"; Rec."Beneficiary ID")
                {
                    ToolTip = 'Specifies the beneficiary id.';
                }
            }
            group(Totals)
            {
                Caption = 'Amounts';

                field("Total Taxable Amount"; Rec."Total Taxable Amount")
                {
                    ToolTip = 'Specifies the total taxable amount.';
                }
                field("Total VAT Amount"; Rec."Total VAT Amount")
                {
                    ToolTip = 'Specifies the total vat amount.';
                }
                field("Total Incl. VAT"; Rec."Total Incl. VAT")
                {
                    ToolTip = 'Specifies the total incl. vat.';
                }
                field("Amount Due"; Rec."Amount Due")
                {
                    ToolTip = 'Specifies the amount due.';
                }
                field("Total Incl. VAT (AED)"; Rec."Total Incl. VAT (AED)")
                {
                    ToolTip = 'Specifies the total incl. vat (aed).';
                }
                field("Total VAT (AED)"; Rec."Total VAT (AED)")
                {
                    ToolTip = 'Specifies the total vat (aed).';
                }
            }
            group(EInvoicing)
            {
                Caption = 'E-Invoicing';

                field("Environment"; Rec."Environment")
                {
                    ToolTip = 'Specifies the environment.';
                }
                field("Purpose"; Rec."Purpose")
                {
                    ToolTip = 'Specifies the purpose.';
                }
                field("Source"; Rec."Source")
                {
                    ToolTip = 'Specifies the source.';
                }
                field("Complyance Document ID"; Rec."Complyance Document ID")
                {
                    ToolTip = 'Specifies the complyance document id.';
                }
                field("Final State"; Rec."Final State")
                {
                    ToolTip = 'Specifies the final state.';
                }
                field("Attempt Count"; Rec."Attempt Count")
                {
                    ToolTip = 'Specifies the attempt count.';
                }
                field("Last HTTP Status"; Rec."Last HTTP Status")
                {
                    ToolTip = 'Specifies the last http status.';
                }
                field("Last Message"; Rec."Last Message")
                {
                    MultiLine = true;
                    ToolTip = 'Specifies the last message.';
                }
                field("No. of Errors"; Rec."No. of Errors")
                {
                    Style = Unfavorable;
                    ToolTip = 'Specifies the no. of errors.';
                }
                field("No. of Warnings"; Rec."No. of Warnings")
                {
                    Style = Ambiguous;
                    ToolTip = 'Specifies how many optional fields are not filled. Warnings never block sending.';
                }
                field("No. of Line Errors"; Rec."No. of Line Errors")
                {
                    Style = Unfavorable;
                    ToolTip = 'Specifies the no. of line errors.';
                }
                field("Last Validated At"; Rec."Last Validated At")
                {
                    ToolTip = 'Specifies the last validated at.';
                }
                field("Last Validated By"; Rec."Last Validated By")
                {
                    ToolTip = 'Specifies the last validated by.';
                }
                field("First Sent At"; Rec."First Sent At")
                {
                    ToolTip = 'Specifies the first sent at.';
                }
                field("Last Sent At"; Rec."Last Sent At")
                {
                    ToolTip = 'Specifies the last sent at.';
                }
                field("Completed At"; Rec."Completed At")
                {
                    ToolTip = 'Specifies the completed at.';
                }
            }
            group(ComplyanceResult)
            {
                Caption = 'Complyance Result';

                field("Complyance State"; Rec."Complyance State")
                {
                    StyleExpr = ResultStyle;
                }
                field("Government Status"; Rec."Government Status")
                {
                    StyleExpr = ResultStyle;
                }
                field("FTA Approval"; Rec."FTA Approval")
                {
                    StyleExpr = ResultStyle;
                }
                field("Peppol Status"; Rec."Peppol Status") { }
                field("Government Internal Status"; Rec."Government Internal Status") { }
                field("Government Response Code"; Rec."Government Response Code") { }
                field("Government Status At"; Rec."Government Status At") { }
                field("Validation Result"; Rec."Validation Result") { }
                field("Compliance UUID"; Rec."Compliance UUID") { }
                field("Failure Reason"; Rec."Failure Reason")
                {
                    MultiLine = true;
                    Style = Unfavorable;
                }
                field("Last Status Check At"; Rec."Last Status Check At") { }
            }
            part(Lines; "I2I E-Invoice Lines")
            {
                ApplicationArea = All;
                Caption = 'Lines';
                SubPageLink = "Entry No." = field("Entry No.");
            }
            part(Errors; "I2I E-Invoice Errors")
            {
                ApplicationArea = All;
                Caption = 'Errors';
                SubPageLink = "Entry No." = field("Entry No.");
            }
            part(ActivityPart; "I2I E-Invoice Activity")
            {
                ApplicationArea = All;
                Caption = 'Activity';
                SubPageLink = "I2I Document Type" = field("Document Type"), "I2I Document No." = field("Document No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Revalidate)
            {
                ApplicationArea = All;
                Visible = EInvoicingEnabled;
                Caption = 'Revalidate';
                Image = Refresh;
                ToolTip = 'Re-read the posted document, refresh the header and lines, and run all checks again';

                trigger OnAction()
                begin
                    HeaderMgt.Revalidate(Rec."Document Type", Rec."Document No.", true);
                    CurrPage.Update(false);
                end;
            }
            action(SendNow)
            {
                ApplicationArea = All;
                Visible = EInvoicingEnabled;
                Caption = 'Send Now';
                Image = SendTo;
                ToolTip = 'Revalidate and send this document to Complyance now';

                trigger OnAction()
                begin
                    HeaderMgt.SendNow(Rec."Document Type", Rec."Document No.");
                    CurrPage.Update(false);
                end;
            }
            action(CheckStatus)
            {
                ApplicationArea = All;
                Visible = EInvoicingEnabled;
                Caption = 'Check Status Now';
                Image = Status;
                ToolTip = 'Ask Complyance for the current status of this document';

                trigger OnAction()
                begin
                    HeaderMgt.CheckStatusNow(Rec."Document Type", Rec."Document No.");
                    CurrPage.Update(false);
                end;
            }
            action(ResetToOpen)
            {
                ApplicationArea = All;
                Visible = EInvoicingEnabled;
                Caption = 'Reset to Open';
                Image = ReOpen;
                ToolTip = 'Make a rejected or failed document available to the SEND job again';

                trigger OnAction()
                begin
                    HeaderMgt.ResetToOpen(Rec."Document Type", Rec."Document No.");
                    CurrPage.Update(false);
                end;
            }
        }
        area(Navigation)
        {
            action(PostedDocument)
            {
                ApplicationArea = All;
                Caption = 'Posted Document';
                Image = Document;
                ToolTip = 'Open the posted invoice or credit memo';

                trigger OnAction()
                begin
                    HeaderMgt.OpenPostedDocument(Rec);
                end;
            }
            action(RequestJSON)
            {
                ApplicationArea = All;
                Caption = 'Request JSON';
                Image = XMLFile;
                ToolTip = 'Show the last request sent to Complyance';

                trigger OnAction()
                begin
                    ShowText(Rec.GetBlobText(Rec.FieldNo("Request JSON")));
                end;
            }
            action(ResponseJSON)
            {
                ApplicationArea = All;
                Caption = 'Response JSON';
                Image = XMLFile;
                ToolTip = 'Show the last response from Complyance';

                trigger OnAction()
                begin
                    ShowText(Rec.GetBlobText(Rec.FieldNo("Response JSON")));
                end;
            }
            action(Activity)
            {
                ApplicationArea = All;
                Caption = 'Log Entries';
                Image = Log;
                ToolTip = 'Open the e-invoice log entries of this document: every send, rejection, technical error and status check, with request and response.';

                trigger OnAction()
                var
                    LogEntry: Record "I2I E-Invoice Log Entry";
                begin
                    LogEntry.SetRange("I2I Document Type", Rec."Document Type");
                    LogEntry.SetRange("I2I Document No.", Rec."Document No.");
                    Page.Run(Page::"I2I E-Invoice Log Entires", LogEntry);
                end;
            }
        }
        area(Promoted)
        {
            group(Category_Process)
            {
                Caption = 'Process';

                actionref(Revalidate_Promoted; Revalidate) { }
                actionref(SendNow_Promoted; SendNow) { }
                actionref(CheckStatus_Promoted; CheckStatus) { }
                actionref(ResetToOpen_Promoted; ResetToOpen) { }
            }
            group(Category_Navigate)
            {
                Caption = 'Navigate';

                actionref(PostedDocument_Promoted; PostedDocument) { }
                actionref(RequestJSON_Promoted; RequestJSON) { }
                actionref(ResponseJSON_Promoted; ResponseJSON) { }
                actionref(Activity_Promoted; Activity) { }
            }
        }
    }

    var
        HeaderMgt: Codeunit "I2I E-Invoice Header Mgt.";
        EInvoicingEnabled: Boolean;
        StatusStyle: Text;
        FTAStatusStyle: Text;
        ResultStyle: Text;

    // Revalidate, Send, Check Status and Reset are shown only while e-invoicing is enabled on E-Invoice Setup.
    trigger OnOpenPage()
    var
        Helper: Codeunit "I2I E-Inv. Data Helper";
    begin
        EInvoicingEnabled := Helper.IsEnabled();
    end;

    trigger OnAfterGetRecord()
    begin
        StatusStyle := GetStatusStyle(Rec.Status);
        FTAStatusStyle := HeaderMgt.GetFTAStatusStyle(Rec."FTA Status");
        ResultStyle := GetResultStyle();
    end;

    // Green when the tax authority accepted it, red when something is wrong, yellow while in progress.
    local procedure GetResultStyle(): Text
    begin
        if Rec."Failure Reason" <> '' then
            exit('Unfavorable');
        if (UpperCase(Rec."Government Status") = 'VALID') or (UpperCase(Rec."FTA Approval") = 'APPROVED') or
           (LowerCase(Rec."Complyance State") = 'final_valid')
        then
            exit('Favorable');
        if Rec."Complyance State" <> '' then
            exit('Ambiguous');
        exit('Standard');
    end;

    local procedure GetStatusStyle(Status: Enum "I2I E-Invoice Status"): Text
    begin
        case Status of
            Status::Processed:
                exit('Favorable');
            Status::Failed, Status::Rejected, Status::"Validation Error", Status::Error:
                exit('Unfavorable');
            Status::"In Progress", Status::Open:
                exit('Ambiguous');
        end;
        exit('Standard');
    end;

    local procedure ShowText(Value: Text)
    var
        PayloadViewer: Page "I2I E-Invoice Payload Viewer";
    begin
        if Value = '' then begin
            Message('Nothing has been stored yet.');
            exit;
        end;
        PayloadViewer.SetPayload(Value);
        PayloadViewer.RunModal();
    end;
}
