page 50218 "I2I E-Invoice Payload Viewer"
{
    ApplicationArea = All;
    Caption = 'I2I E-Invoice Payload Viewer';
    PageType = StandardDialog;

    layout
    {
        area(Content)
        {
            field(Payload; PayloadText)
            {
                ApplicationArea = All;
                Caption = 'Payload';
                MultiLine = true;
                Editable = false;
                ToolTip = 'Displays the selected e-invoice payload.';
            }
        }
    }

    var
        PayloadText: Text;

    procedure SetPayload(NewPayload: Text)
    begin
        PayloadText := NewPayload;
    end;
}
