pageextension 50218 "I2I Posted Sales Cr. Memo" extends "Posted Sales Credit Memo"
{
    actions
    {
        addlast(Processing)
        {
            group("E-Invoicing")
            {
                Caption = 'E-Invoicing';
                Image = Export;
                action("I2I Revalidate E-Invoice")
                {
                    ApplicationArea = All;
                    Caption = 'Revalidate E-Invoice';
                    ToolTip = 'Re-read this posted credit memo, refresh its E-Invoice header and lines, and run all checks. If it passes, it becomes Open for sending.';
                    Image = Refresh;
                    Visible = InScope;
                    Enabled = CanRevalidate;

                    trigger OnAction()
                    var
                        HeaderMgt: Codeunit "I2I E-Invoice Header Mgt.";
                    begin
                        HeaderMgt.Revalidate(Enum::"Sales Document Type"::"Credit Memo", Rec."No.", true);
                        CurrPage.Update(false);
                    end;
                }
                action("I2I Open E-Invoice")
                {
                    ApplicationArea = All;
                    Caption = 'E-Invoice';
                    ToolTip = 'Open the e-invoice header, lines, errors and activity for this posted credit memo.';
                    Image = Document;

                    trigger OnAction()
                    var
                        HeaderMgt: Codeunit "I2I E-Invoice Header Mgt.";
                    begin
                        HeaderMgt.OpenEInvoice(Enum::"Sales Document Type"::"Credit Memo", Rec."No.");
                    end;
                }
                action("I2I Send E-Invoice Now")
                {
                    ApplicationArea = All;
                    Caption = 'Send E-Invoice Now';
                    ToolTip = 'Revalidate and send this posted credit memo to Complyance now.';
                    Image = SendTo;
                    Visible = InScope;
                    Enabled = CanRevalidate;

                    trigger OnAction()
                    var
                        HeaderMgt: Codeunit "I2I E-Invoice Header Mgt.";
                    begin
                        HeaderMgt.SendNow(Enum::"Sales Document Type"::"Credit Memo", Rec."No.");
                        CurrPage.Update(false);
                    end;
                }
                action("I2I Reset E-Invoice to Open")
                {
                    ApplicationArea = All;
                    Caption = 'Reset to Open';
                    ToolTip = 'Reset a failed e-invoice for another Job Queue attempt.';
                    Image = ReOpen;
                    Visible = InScope;
                    Enabled = CanReset;

                    trigger OnAction()
                    var
                        HeaderMgt: Codeunit "I2I E-Invoice Header Mgt.";
                    begin
                        HeaderMgt.ResetToOpen(Enum::"Sales Document Type"::"Credit Memo", Rec."No.");
                        CurrPage.Update(false);
                    end;
                }
                action("I2I E-Invoice Log Entries")
                {
                    ApplicationArea = All;
                    Caption = 'E-Invoice Log Entries';
                    ToolTip = 'View the e-invoice log entries for this posted credit memo.';
                    Image = Log;

                    trigger OnAction()
                    var
                        LogEntry: Record "I2I E-Invoice Log Entry";
                    begin
                        LogEntry.SetRange("I2I Document Type", Enum::"Sales Document Type"::"Credit Memo");
                        LogEntry.SetRange("I2I Document No.", Rec."No.");
                        Page.Run(Page::"I2I E-Invoice Log Entires", LogEntry);
                    end;
                }
                action("I2I Export Credit Memo JSON")
                {
                    ApplicationArea = All;
                    Caption = 'Export E-Invoice JSON';
                    ToolTip = 'Export the posted sales credit memo as an e-invoice JSON file.';
                    Visible = InScope;
                    Image = Export;

                    trigger OnAction()
                    var
                        JSONExport: Codeunit "I2I E-Inv. JSON Export";
                        DocumentType: Enum "Sales Document Type";
                    begin
                        JSONExport.ExportJSON(Rec."No.", DocumentType::"Credit Memo");
                    end;
                }
            }
        }
        // Home tab: an E-Invoicing menu next to the standard actions.
        addlast(Category_Process)
        {
            group(I2I_Category_EInvoicing)
            {
                Caption = 'E-Invoicing';
                Image = ElectronicDoc;

                actionref(I2I_OpenEInvoice_Promoted; "I2I Open E-Invoice") { }
                actionref(I2I_Revalidate_Promoted; "I2I Revalidate E-Invoice") { }
                actionref(I2I_SendNow_Promoted; "I2I Send E-Invoice Now") { }
                actionref(I2I_Reset_Promoted; "I2I Reset E-Invoice to Open") { }
                actionref(I2I_LogEntries_Promoted; "I2I E-Invoice Log Entries") { }
            }
        }
    }
    var
        CanRevalidate: Boolean;
        CanReset: Boolean;
        InScope: Boolean;
        EInvoiceHelper: Codeunit "I2I E-Inv. Data Helper";

    trigger OnAfterGetCurrRecord()
    begin
        // Revalidate / Send / Reset are shown only for documents in the e-invoicing scope: posted on or after
        // the Go-Live Date, or in the testing period (Test Start Date, outside PROD). The status decides Enabled.
        InScope := EInvoiceHelper.IsEInvoicingActive(Rec."Posting Date");
        CanRevalidate := not (Rec."I2I E-Invoice Status" in [Rec."I2I E-Invoice Status"::"In Progress", Rec."I2I E-Invoice Status"::Processed]);
        CanReset := (Rec."I2I E-Invoice Status" in [Rec."I2I E-Invoice Status"::Error, Rec."I2I E-Invoice Status"::Failed, Rec."I2I E-Invoice Status"::Validated, Rec."I2I E-Invoice Status"::Rejected, Rec."I2I E-Invoice Status"::"Validation Error"]);
    end;
}
