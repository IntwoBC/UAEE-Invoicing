tableextension 50219 "I2I Reason Code" extends "Reason Code"
{
    // C07.1 fallback: Reason Code is Code[10] in BC and cannot be lengthened, so each
    // reason code used on credit memos is linked to a PINT AE credit note reason here.
    fields
    {
        field(50200; "I2I Credit Note Reason"; Enum "I2I Credit Note Reason")
        {
            Caption = 'Credit Note Reason (PINT AE)';
            DataClassification = CustomerContent;
        }
    }
}
