page 50227 "I2I Reason Code"
{
    ApplicationArea = All;
    Caption = 'Select Reason Code';
    PageType = StandardDialog;

    layout
    {
        area(Content)
        {
            group(General)
            {
                ShowCaption = false;
                InstructionalText = 'Please select the Reason Code before you correct or cancel this invoice.';

                field(InvoiceNo; InvoiceNo)
                {
                    Caption = 'Posted Invoice No.';
                    ToolTip = 'Specifies the posted sales invoice that you are correcting or cancelling.';
                    Editable = false;
                }
                field(ReasonCode; ReasonCode)
                {
                    Caption = 'Reason Code';
                    ToolTip = 'Specifies why the invoice is corrected or cancelled. It is copied to the corrective credit memo.';
                    TableRelation = "Reason Code";
                    ShowMandatory = true;

                    trigger OnValidate()
                    begin
                        UpdateDescription();
                    end;
                }
                field(ReasonDescription; ReasonDescription)
                {
                    Caption = 'Description';
                    ToolTip = 'Specifies the description of the selected reason code.';
                    Editable = false;
                }
            }
        }
    }

    // The user cannot click OK until a reason code is selected.
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        if CloseAction <> Action::OK then
            exit(true);
        if ReasonCode = '' then
            Error(ReasonCodeRequiredErr);
        exit(true);
    end;

    procedure SetInvoiceNo(NewInvoiceNo: Code[20])
    begin
        InvoiceNo := NewInvoiceNo;
    end;

    procedure GetReasonCode(): Code[10]
    begin
        exit(ReasonCode);
    end;

    local procedure UpdateDescription()
    var
        ReasonCodeRec: Record "Reason Code";
    begin
        ReasonDescription := '';
        if ReasonCodeRec.Get(ReasonCode) then
            ReasonDescription := ReasonCodeRec.Description;
    end;

    var
        InvoiceNo: Code[20];
        ReasonCode: Code[10];
        ReasonDescription: Text[100];
        ReasonCodeRequiredErr: Label 'Please select a Reason Code.';
}
