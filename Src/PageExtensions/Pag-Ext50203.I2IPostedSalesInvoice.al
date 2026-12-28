pageextension 50203 "I2I Posted Sales Invoice" extends "Posted Sales Invoice"
{
    layout
    {
        modify("Sell-to County")
        {
            Visible = false;
        }
        modify("Bill-to County")
        {
            Visible = false;
        }
        modify("Ship-to County")
        {
            Visible = false;
        }
        addafter("Sell-to Country/Region Code")
        {
            field("I2I Sell-to County"; Rec."I2I Sell-to County")
            {
                ApplicationArea = All;
                CaptionClass = '3,' + SellToCountyCaption;
                ToolTip = 'Specifies the county, state, or emirate of the sell-to address.';
            }
        }
        addafter("Bill-to Country/Region Code")
        {
            field("I2I Bill-to County"; Rec."I2I Bill-to County")
            {
                ApplicationArea = All;
                CaptionClass = '3,' + BillToCountyCaption;
                ToolTip = 'Specifies the county, state, or emirate of the bill-to address.';
            }
        }
        addafter("Ship-to Country/Region Code")
        {
            field("I2I Ship-to County"; Rec."I2I Ship-to County")
            {
                ApplicationArea = All;
                CaptionClass = '3,' + ShipToCountyCaption;
                ToolTip = 'Specifies the county, state, or emirate of the ship-to address.';
            }
        }
        addafter("Invoice Details")
        {
            group("E-Invoicing")
            {
                field("I2I Transaction Type"; Rec."Transaction Type")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the transaction type that decides the e-invoice modifiers (export, free trade zone, continuous supply, out of scope, and so on).';
                }
                field("I2I Remittance Reference"; Rec."I2I Remittance Reference")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the Remittance Reference field.', Comment = '%';
                }
                field("I2I Invoice Period Start Date"; Rec."I2I Invoice Period Start Date")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the Invoicing Period Start Date field.', Comment = '%';
                }
                field("I2I Invoice Period End Date"; Rec."I2I Invoice Period End Date")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the Invoicing Period End Date field.', Comment = '%';
                }
                field("I2I Customs Reference"; Rec."I2I Customs Reference")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the Customs Reference field.', Comment = '%';
                }
                field("I2I Billing Frequency"; Rec."I2I Billing Frequency")
                {
                    ApplicationArea = All;
                }
                field("I2I Billing Frequency Note"; Rec."I2I Billing Frequency Note")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies how often the supply is billed when Billing Frequency is Others. It is sent to Complyance as the invoice note.';
                }
                field("E-Invoice Status"; Rec."I2I E-Invoice Status")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the status of the e-invoice at the ASP (Complyance).';
                }
                field("I2I FTA Status"; Rec."I2I FTA Status")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the result of the tax authority (FTA): Submitted, Acknowledged, Accepted or Rejected.';
                }
            }
        }
    }
    actions
    {
        addlast(Processing)
        {
            group("I2I E-Invoicing")
            {
                Caption = 'E-Invoicing';
                Image = Export;

                action("I2I Revalidate E-Invoice")
                {
                    ApplicationArea = All;
                    Caption = 'Revalidate E-Invoice';
                    ToolTip = 'Re-read this posted invoice, refresh its E-Invoice header and lines, and run all checks. If it passes, it becomes Open for sending.';
                    Image = Refresh;
                    Visible = InScope;
                    Enabled = CanRevalidate;

                    trigger OnAction()
                    var
                        HeaderMgt: Codeunit "I2I E-Invoice Header Mgt.";
                    begin
                        HeaderMgt.Revalidate(Enum::"Sales Document Type"::Invoice, Rec."No.", true);
                        CurrPage.Update(false);
                    end;
                }
                action("I2I Open E-Invoice")
                {
                    ApplicationArea = All;
                    Caption = 'E-Invoice';
                    ToolTip = 'Open the e-invoice header, lines, errors and activity for this posted invoice.';
                    Image = Document;

                    trigger OnAction()
                    var
                        HeaderMgt: Codeunit "I2I E-Invoice Header Mgt.";
                    begin
                        HeaderMgt.OpenEInvoice(Enum::"Sales Document Type"::Invoice, Rec."No.");
                    end;
                }
                action("I2I Send E-Invoice Now")
                {
                    ApplicationArea = All;
                    Caption = 'Send E-Invoice Now';
                    ToolTip = 'Revalidate and send this posted invoice to Complyance now.';
                    Image = SendTo;
                    Visible = InScope;
                    Enabled = CanRevalidate;

                    trigger OnAction()
                    var
                        HeaderMgt: Codeunit "I2I E-Invoice Header Mgt.";
                    begin
                        HeaderMgt.SendNow(Enum::"Sales Document Type"::Invoice, Rec."No.");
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
                        HeaderMgt.ResetToOpen(Enum::"Sales Document Type"::Invoice, Rec."No.");
                        CurrPage.Update(false);
                    end;
                }
                action("I2I E-Invoice Log Entries")
                {
                    ApplicationArea = All;
                    Caption = 'E-Invoice Log Entries';
                    ToolTip = 'View the e-invoice log entries for this posted invoice.';
                    Image = Log;

                    trigger OnAction()
                    var
                        LogEntry: Record "I2I E-Invoice Log Entry";
                    begin
                        LogEntry.SetRange("I2I Document Type", Enum::"Sales Document Type"::Invoice);
                        LogEntry.SetRange("I2I Document No.", Rec."No.");
                        Page.Run(Page::"I2I E-Invoice Log Entires", LogEntry);
                    end;
                }
                action("I2I Export Invoice JSON")
                {
                    ApplicationArea = All;
                    Caption = 'Export E-Invoice JSON';
                    ToolTip = 'Export the posted sales invoice as an e-invoice JSON file.';
                    Visible = InScope;
                    Image = Export;

                    trigger OnAction()
                    var
                        JSONExport: Codeunit "I2I E-Inv. JSON Export";
                        DocumentType: Enum "Sales Document Type";
                    begin
                        JSONExport.ExportJSON(Rec."No.", DocumentType::Invoice);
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
        CountyCaptionMgt: Codeunit "I2I County Caption Service";
        SellToCountyCaption: Text;
        BillToCountyCaption: Text;
        ShipToCountyCaption: Text;

    trigger OnAfterGetCurrRecord()
    begin
        // Revalidate / Send / Reset are shown only for documents in the e-invoicing scope: posted on or after
        // the Go-Live Date, or in the testing period (Test Start Date, outside PROD). The status decides Enabled.
        InScope := EInvoiceHelper.IsEInvoicingActive(Rec."Posting Date");
        CanRevalidate := not (Rec."I2I E-Invoice Status" in [Rec."I2I E-Invoice Status"::"In Progress", Rec."I2I E-Invoice Status"::Processed]);
        CanReset := (Rec."I2I E-Invoice Status" in [Rec."I2I E-Invoice Status"::Error, Rec."I2I E-Invoice Status"::Failed, Rec."I2I E-Invoice Status"::Validated, Rec."I2I E-Invoice Status"::Rejected, Rec."I2I E-Invoice Status"::"Validation Error"]);
        SellToCountyCaption := CountyCaptionMgt.GetCountyCaption(Rec."Sell-to Country/Region Code");
        BillToCountyCaption := CountyCaptionMgt.GetCountyCaption(Rec."Bill-to Country/Region Code");
        ShipToCountyCaption := CountyCaptionMgt.GetCountyCaption(Rec."Ship-to Country/Region Code");
    end;
}
