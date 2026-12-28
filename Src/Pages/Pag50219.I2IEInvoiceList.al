page 50219 "I2I E-Invoice List"
{
    ApplicationArea = All;
    Caption = 'E-Invoices';
    PageType = List;
    SourceTable = "I2I E-Invoice Header";
    CardPageId = "I2I E-Invoice Document";
    UsageCategory = Lists;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;
    SourceTableView = sorting("Entry No.") order(descending);

    layout
    {
        area(Content)
        {
            repeater(Documents)
            {
                field("Document Type"; Rec."Document Type")
                {
                    ToolTip = 'Specifies the document type.';
                }
                field("Document No."; Rec."Document No.")
                {
                    ToolTip = 'Specifies the document no.';
                }
                field("Posting Date"; Rec."Posting Date")
                {
                    ToolTip = 'Specifies the posting date.';
                }
                field("Status"; Rec."Status")
                {
                    StyleExpr = StatusStyle;
                }
                field("FTA Status"; Rec."FTA Status")
                {
                    StyleExpr = FTAStatusStyle;
                }
                field("Customer No."; Rec."Customer No.")
                {
                    ToolTip = 'Specifies the customer no.';
                }
                field("Buyer Name"; Rec."Buyer Name")
                {
                    ToolTip = 'Specifies the buyer name.';
                }
                field("Currency Code"; Rec."Currency Code")
                {
                    ToolTip = 'Specifies the currency code.';
                }
                field("Total Incl. VAT"; Rec."Total Incl. VAT")
                {
                    ToolTip = 'Specifies the total incl. vat.';
                }
                field("Total Incl. VAT (AED)"; Rec."Total Incl. VAT (AED)")
                {
                    ToolTip = 'Specifies the total incl. vat (aed).';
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
                field("Last Sent At"; Rec."Last Sent At")
                {
                    ToolTip = 'Specifies the last sent at.';
                }
                field("Last Message"; Rec."Last Message")
                {
                    ToolTip = 'Specifies the last message.';
                }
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
