pageextension 50214 "I2I Sales Return Order" extends "Sales Return Order"
{
    layout
    {
        modify("Transaction Type")
        {
            ShowMandatory = EInvoicingEnabled;
        }
        modify("Payment Method Code")
        {
            ShowMandatory = EInvoicingEnabled;
        }
        modify("Ship-to Address")
        {
            ShowMandatory = EInvoicingEnabled and EInvExport;
        }
        modify("Ship-to City")
        {
            ShowMandatory = EInvoicingEnabled and EInvExport;
        }
        modify("Ship-to Country/Region Code")
        {
            ShowMandatory = EInvoicingEnabled and EInvExport;
        }
        modify("Applies-to Doc. Type")
        {
            ShowMandatory = EInvoicingEnabled;
        }
        modify("Applies-to Doc. No.")
        {
            ShowMandatory = EInvoicingEnabled;
        }
        modify("Bill-to Name")
        {
            ShowMandatory = EInvoicingEnabled;
        }
        modify("Bill-to Address")
        {
            ShowMandatory = EInvoicingEnabled;
        }
        modify("Bill-to City")
        {
            ShowMandatory = EInvoicingEnabled;
        }
        modify("Bill-to Country/Region Code")
        {
            ShowMandatory = EInvoicingEnabled;
        }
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
                ShowMandatory = EInvoicingEnabled and BillToIsUAE;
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
        addafter("Applies-to Doc. No.")
        {
            field("I2I Reason Code"; Rec."Reason Code")
            {
                ApplicationArea = All;
                Caption = 'Reason Code';
                ShowMandatory = EInvoicingEnabled;
                ToolTip = 'Specifies the reason for the return. Its Credit Note Reason is sent to Complyance (BTAE-03).';
            }
        }
        addafter("Invoice Details")
        {
            group("E-Invoicing")
            {
                field("I2I E-Invoice Validated"; Rec."I2I E-Invoice Validated")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("I2I Remittance Reference"; Rec."I2I Remittance Reference")
                {
                    ApplicationArea = All;
                }
                field("I2I Invoice Period Start Date"; Rec."I2I Invoice Period Start Date")
                {
                    ShowMandatory = EInvoicingEnabled and EInvContinuous;
                    ApplicationArea = All;
                }
                field("I2I Invoice Period End Date"; Rec."I2I Invoice Period End Date")
                {
                    ShowMandatory = EInvoicingEnabled and EInvContinuous;
                    ApplicationArea = All;
                }
                field("I2I Customs Reference"; Rec."I2I Customs Reference")
                {
                    ApplicationArea = All;
                }
                field("I2I Billing Frequency"; Rec."I2I Billing Frequency")
                {
                    ShowMandatory = EInvoicingEnabled and EInvContinuous;
                    ApplicationArea = All;
                }
                field("I2I Billing Frequency Note"; Rec."I2I Billing Frequency Note")
                {
                    ShowMandatory = EInvoicingEnabled and EInvOthersNote;
                    ApplicationArea = All;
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
                Image = Check;

                action("I2I Validate E-Invoice")
                {
                    ApplicationArea = All;
                    Caption = 'Validate E-Invoice';
                    Visible = EInvoicingEnabled;
                    ToolTip = 'Validate this sales return order for e-invoice (credit note) requirements before posting.';
                    Image = CreditMemo;

                    trigger OnAction()
                    var
                        ErrorDisplay: Codeunit "I2I E-Inv. Error Display";
                        Passed: Boolean;
                    begin
                        CurrPage.SaveRecord();
                        Passed := ErrorDisplay.CheckSalesDocument(Rec);
                        // Posting is allowed only while this stays set and the document is unchanged.
                        Rec.SetEInvoiceValidated(Passed);
                        CurrPage.Update(false);
                        if Passed then
                            Message('The sales return order passed e-invoice validation and is ready for posting.');
                    end;
                }
            }
        }
        // Home tab: Validate E-Invoice next to the standard actions.
        addlast(Category_Process)
        {
            actionref(I2I_ValidateEInvoice_Promoted; "I2I Validate E-Invoice") { }
        }
    }
    var
        CountyCaptionMgt: Codeunit "I2I County Caption Service";
        EInvoiceHelper: Codeunit "I2I E-Inv. Data Helper";
        EInvoicingEnabled: Boolean;
        EInvExport: Boolean;
        EInvContinuous: Boolean;
        EInvOthersNote: Boolean;
        BillToIsUAE: Boolean;
        SellToCountyCaption: Text;
        BillToCountyCaption: Text;
        ShipToCountyCaption: Text;

    trigger OnOpenPage()
    begin
        EInvoicingEnabled := EInvoiceHelper.IsEnabled();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        BillToIsUAE := EInvoiceHelper.GetCountryISO(Rec."Bill-to Country/Region Code") = 'AE';
        // Red asterisks that depend on the Transaction Type: Ship-to for an export, the invoicing period and
        // Billing Frequency for a continuous supply, the note when the Billing Frequency is Others.
        EInvExport := EInvoiceHelper.HasTransactionFlag(Rec."Transaction Type", 8);
        EInvContinuous := EInvoiceHelper.HasTransactionFlag(Rec."Transaction Type", 5);
        EInvOthersNote := EInvContinuous and (EInvoiceHelper.GetBillingFrequency(Rec."I2I Billing Frequency") = 'OTHERS');
    end;

    trigger OnAfterGetRecord()
    begin
        SellToCountyCaption := CountyCaptionMgt.GetCountyCaption(Rec."Sell-to Country/Region Code");
        BillToCountyCaption := CountyCaptionMgt.GetCountyCaption(Rec."Bill-to Country/Region Code");
        ShipToCountyCaption := CountyCaptionMgt.GetCountyCaption(Rec."Ship-to Country/Region Code");
    end;
}
